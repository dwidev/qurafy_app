import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/localization/localized_copy.dart';
import '../../../../core/services/base_notification_presenter.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../settings/domain/repositories/user_profile_reader.dart';
import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_alarm.dart';
import '../../domain/entities/prayer_schedule.dart'
    show PrayerSchedule, PrayerType;
import '../../domain/repositories/prayer_alarm_scheduler.dart';

/// Penjadwal notifikasi waktu sholat.
///
/// Memakai plugin notifikasi lokal yang sudah diinisialisasi aplikasi
/// ([BaseNotificationPresenter]) supaya tidak ada dua instance plugin yang
/// berebut delegate platform. Bunyi adzan dipasang per kanal (Android) dan per
/// notifikasi (iOS); bila berkas `raw` Android belum ada, plugin menolak dan
/// alarm dijadwalkan ulang sebagai notifikasi senyap alih-alih hilang.
@LazySingleton(as: PrayerAlarmScheduler)
class PrayerAlarmLocalDataSource implements PrayerAlarmScheduler {
  final UserProfileReader _profileReader;

  PrayerAlarmLocalDataSource(this._profileReader);

  static const String adhanChannelId = 'qurafy_prayer_adhan';
  static const String vibrateChannelId = 'qurafy_prayer_vibrate';
  static const String silentChannelId = 'qurafy_prayer_silent';

  /// Nama berkas di `android/app/src/main/res/raw/`.
  static const String androidAdhanSound = 'adhan_full';

  /// Nama berkas bunyi notifikasi iOS, dibundel di target Xcode Runner.
  static const String iosAdhanSound = 'adhan_29s.wav';

  static const String prayerPayloadKey = 'prayer';

  bool _initialized = false;
  bool _launchPayloadRead = false;

  FlutterLocalNotificationsPlugin get _plugin =>
      BaseNotificationPresenter.sharedPlugin ??
      FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize({required String language}) async {
    if (_initialized) return;
    await BaseNotificationPresenter.ensurePluginInitialized();
    await _createChannels(language);
    _initialized = true;
  }

  @override
  Future<void> refreshChannels({required String language}) async {
    await BaseNotificationPresenter.ensurePluginInitialized();
    await _createChannels(language);
  }

  @override
  Future<void> schedule({
    required List<PrayerAlarm> alarms,
    required AdhanSettings settings,
    required String locationName,
    required String language,
    bool audibleInForeground = false,
  }) async {
    await initialize(language: language);
    if (alarms.isEmpty) return;

    final scheduleMode = await _resolveScheduleMode();
    final l10n = await localizationsFor(language);
    debugPrint(
      '[PrayerAlarm] jadwalkan ${alarms.length} alarm, mode=${settings.mode.name}, '
      'iosSound=${settings.mode == PrayerSoundMode.adhan ? iosAdhanSound : '-'}, '
      'bunyiForeground=$audibleInForeground',
    );

    for (final alarm in alarms) {
      final payload = jsonEncode({
        prayerPayloadKey: alarm.prayer.name,
        'scheduledAt': alarm.time.millisecondsSinceEpoch,
      });
      final prayerName = _localizedPrayerName(l10n, alarm.prayer, alarm.time);
      final title = l10n.prayerAlarmTitle(prayerName, _clock(alarm.time));
      final body = l10n.prayerAlarmBody(prayerName, locationName);

      try {
        await _plugin.zonedSchedule(
          alarm.id,
          title,
          body,
          tz.TZDateTime.from(alarm.time, tz.local),
          _detailsFor(
            l10n,
            settings.mode,
            audibleInForeground: audibleInForeground,
          ),
          androidScheduleMode: scheduleMode,
          payload: payload,
        );
      } on PlatformException catch (error) {
        debugPrint(
          '[PrayerAlarm] adzan gagal untuk ${alarm.prayer.name}: '
          '${error.code}; jadwalkan senyap',
        );
        await _scheduleSilently(
          l10n,
          alarm,
          title,
          body,
          payload,
          scheduleMode,
        );
      }
    }
  }

  @override
  Future<bool> canExactAlarm() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    return await android.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<bool> requestExactAlarmPermission() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    await android.requestExactAlarmsPermission();
    return await android.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> cancelAll() async {
    await BaseNotificationPresenter.ensurePluginInitialized();
    await Future.wait([
      for (var id = _firstId; id <= _lastId; id++) _plugin.cancel(id),
    ]);
  }

  @override
  Future<String?> consumeLaunchPayload() async {
    if (_launchPayloadRead) return null;
    _launchPayloadRead = true;

    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp != true) return null;
      return details?.notificationResponse?.payload;
    } catch (error) {
      debugPrint('[PrayerAlarm] gagal membaca payload peluncuran: $error');
      return null;
    }
  }

  static const int _firstId = 7000;
  static const int _lastId = 7199;

  Future<void> _scheduleSilently(
    AppLocalizations l10n,
    PrayerAlarm alarm,
    String title,
    String body,
    String payload,
    AndroidScheduleMode scheduleMode,
  ) async {
    try {
      await _plugin.zonedSchedule(
        alarm.id,
        title,
        body,
        tz.TZDateTime.from(alarm.time, tz.local),
        _detailsFor(l10n, PrayerSoundMode.silent),
        androidScheduleMode: scheduleMode,
        payload: payload,
      );
    } catch (error) {
      debugPrint('[PrayerAlarm] alarm ${alarm.prayer.name} dilewati: $error');
    }
  }

  /// Tanpa izin exact, Android memberi jendela sampai satu jam, sehingga
  /// notifikasi bisa terasa tidak muncul saat perangkat tidur.
  Future<AndroidScheduleMode> _resolveScheduleMode() async {
    if (await canExactAlarm()) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _createChannels(String language) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;

    // Id kanal sengaja tetap: mendaftarkan id yang sama dengan nama baru
    // mengganti nama/deskripsi kanal yang sudah ada di pengaturan Android.
    final l10n = await localizationsFor(language);
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        adhanChannelId,
        l10n.prayerChannelAdhanName,
        description: l10n.prayerChannelAdhanDescription,
        importance: Importance.max,
        sound: const RawResourceAndroidNotificationSound(androidAdhanSound),
        enableVibration: false,
      ),
    );
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        vibrateChannelId,
        l10n.prayerChannelVibrateName,
        description: l10n.prayerChannelVibrateDescription,
        importance: Importance.high,
        playSound: false,
        enableVibration: true,
      ),
    );
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        silentChannelId,
        l10n.prayerChannelSilentName,
        description: l10n.prayerChannelSilentDescription,
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
  }

  NotificationDetails _detailsFor(
    AppLocalizations l10n,
    PrayerSoundMode mode, {
    bool audibleInForeground = false,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelFor(mode),
        _channelName(l10n, mode),
        channelDescription: _channelDescription(l10n, mode),
        importance: mode == PrayerSoundMode.silent
            ? Importance.defaultImportance
            : Importance.max,
        priority: mode == PrayerSoundMode.silent
            ? Priority.defaultPriority
            : Priority.high,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        playSound: mode == PrayerSoundMode.adhan,
        sound: mode == PrayerSoundMode.adhan
            ? const RawResourceAndroidNotificationSound(androidAdhanSound)
            : null,
        enableVibration: mode == PrayerSoundMode.vibrateOnly,
      ),
      iOS: DarwinNotificationDetails(
        sound: mode == PrayerSoundMode.adhan ? iosAdhanSound : null,
        presentSound: audibleInForeground,
        presentBanner: true,
        presentList: true,
        presentAlert: true,
      ),
    );
  }

  String _channelFor(PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return adhanChannelId;
      case PrayerSoundMode.vibrateOnly:
        return vibrateChannelId;
      case PrayerSoundMode.silent:
        return silentChannelId;
    }
  }

  String _channelName(AppLocalizations l10n, PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return l10n.prayerChannelAdhanName;
      case PrayerSoundMode.vibrateOnly:
        return l10n.prayerChannelVibrateName;
      case PrayerSoundMode.silent:
        return l10n.prayerChannelSilentName;
    }
  }

  String _channelDescription(AppLocalizations l10n, PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return l10n.prayerChannelAdhanDescription;
      case PrayerSoundMode.vibrateOnly:
        return l10n.prayerChannelVibrateDescription;
      case PrayerSoundMode.silent:
        return l10n.prayerChannelSilentDescription;
    }
  }

  String _localizedPrayerName(
    AppLocalizations l10n,
    PrayerType type,
    DateTime date,
  ) {
    if (PrayerSchedule.isJumuah(type, date, _profileReader.gender)) {
      return l10n.prayerJumuah;
    }
    return switch (type) {
      PrayerType.subuh => l10n.prayerFajr,
      PrayerType.terbit => l10n.prayerSunrise,
      PrayerType.dzuhur => l10n.prayerDhuhr,
      PrayerType.ashar => l10n.prayerAsr,
      PrayerType.maghrib => l10n.prayerMaghrib,
      PrayerType.isya => l10n.prayerIsha,
    };
  }

  String _clock(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
