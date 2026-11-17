import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/services/base_notification_presenter.dart';
import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_alarm.dart';
import '../../domain/entities/prayer_schedule.dart';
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
  Future<void> initialize() async {
    if (_initialized) return;
    await BaseNotificationPresenter.ensurePluginInitialized();
    await _createChannels();
    _initialized = true;
  }

  @override
  Future<void> schedule({
    required List<PrayerAlarm> alarms,
    required AdhanSettings settings,
    required String locationName,
    bool audibleInForeground = false,
  }) async {
    await initialize();
    if (alarms.isEmpty) return;

    final scheduleMode = await _resolveScheduleMode();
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
      final title =
          '${PrayerSchedule.getPrayerName(alarm.prayer)} ${_clock(alarm.time)}';
      final body =
          'Waktu ${PrayerSchedule.getPrayerName(alarm.prayer)} '
          'telah masuk — $locationName';

      try {
        await _plugin.zonedSchedule(
          alarm.id,
          title,
          body,
          tz.TZDateTime.from(alarm.time, tz.local),
          _detailsFor(settings.mode, audibleInForeground: audibleInForeground),
          androidScheduleMode: scheduleMode,
          payload: payload,
        );
      } on PlatformException catch (error) {
        debugPrint(
          '[PrayerAlarm] adzan gagal untuk ${alarm.prayer.name}: '
          '${error.code}; jadwalkan senyap',
        );
        await _scheduleSilently(alarm, title, body, payload, scheduleMode);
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
    await initialize();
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
        _detailsFor(PrayerSoundMode.silent),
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

  Future<void> _createChannels() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;

    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        adhanChannelId,
        'Adzan',
        description: 'Suara adzan saat masuk waktu sholat.',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound(androidAdhanSound),
        enableVibration: false,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        vibrateChannelId,
        'Getar waktu sholat',
        description: 'Getar tanpa suara saat masuk waktu sholat.',
        importance: Importance.high,
        playSound: false,
        enableVibration: true,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        silentChannelId,
        'Notifikasi waktu sholat',
        description: 'Pemberitahuan tanpa suara dan tanpa getar.',
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
  }

  NotificationDetails _detailsFor(
    PrayerSoundMode mode, {
    bool audibleInForeground = false,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelFor(mode),
        _channelName(mode),
        channelDescription: _channelDescription(mode),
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

  String _channelName(PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return 'Adzan';
      case PrayerSoundMode.vibrateOnly:
        return 'Getar waktu sholat';
      case PrayerSoundMode.silent:
        return 'Notifikasi waktu sholat';
    }
  }

  String _channelDescription(PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return 'Suara adzan saat masuk waktu sholat.';
      case PrayerSoundMode.vibrateOnly:
        return 'Getar tanpa suara saat masuk waktu sholat.';
      case PrayerSoundMode.silent:
        return 'Pemberitahuan tanpa suara dan tanpa getar.';
    }
  }

  String _clock(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
