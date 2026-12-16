import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/localization/localized_copy.dart';
import '../../../../core/services/base_notification_presenter.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../haid/domain/repositories/haid_status_reader.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_reminder.dart';
import '../../domain/repositories/habit_reminder_scheduler.dart';

/// Penjadwal notifikasi lokal pengingat habit.
///
/// Memakai plugin bersama aplikasi supaya tidak ada dua instance yang berebut
/// delegate platform. Satu habit = satu notifikasi harian berulang.
@LazySingleton(as: HabitReminderScheduler)
class HabitReminderSchedulerLocalDataSource implements HabitReminderScheduler {
  static const String channelId = 'qurafy_habit_alarm';

  static const int _firstId = 7200;
  static const int _lastId = 8199;

  final SharedPreferences _prefs;

  bool _initialized = false;

  HabitReminderSchedulerLocalDataSource(this._prefs);

  FlutterLocalNotificationsPlugin? get _plugin =>
      BaseNotificationPresenter.sharedPlugin;

  /// Konfigurasi kanal untuk [l10n]. Id sengaja tetap lintas bahasa; nama dan
  /// deskripsi saja yang berganti.
  @visibleForTesting
  static AndroidNotificationChannel channelFor(AppLocalizations l10n) {
    return AndroidNotificationChannel(
      channelId,
      l10n.habitChannelName,
      description: l10n.habitChannelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
  }

  @override
  Future<void> sync(
    List<Habit> habits, {
    required DateTime now,
    required String language,
  }) async {
    await _initialize(language);
    final plugin = _plugin;
    if (plugin == null) return;

    final ids = _readIds();
    await _cancelMapped(plugin, ids.values);

    final active = habits.where((habit) => _hasReminder(habit, now)).toList();
    final used = <int>{};
    final nextIds = <String, int>{};

    for (final habit in active) {
      final id = ids[habit.id] ?? _allocateId(ids.values, used);
      if (id == null) {
        debugPrint('[HabitReminder] slot notifikasi habis, lewati ${habit.id}');
        continue;
      }
      used.add(id);
      nextIds[habit.id] = id;
      await _schedule(plugin, habit, id, now, language);
    }

    await _writeIds(nextIds);
  }

  @override
  Future<void> cancelAll() async {
    await BaseNotificationPresenter.ensurePluginInitialized();
    final plugin = _plugin;
    if (plugin == null) return;

    final ids = _readIds();
    await _cancelMapped(plugin, ids.values);
    await _prefs.remove(StorageKeys.habitReminderIds);
  }

  bool get _isHaidActive {
    if (!getIt.isRegistered<HaidStatusReader>()) return false;
    return getIt<HaidStatusReader>().isActive;
  }

  bool _hasReminder(Habit habit, DateTime now) {
    if (habit.isFasting && _isHaidActive) return false;
    return !habit.isPrayer &&
        habit.status == HabitStatus.active &&
        habit.source == HabitSource.manual &&
        !habit.isUpcomingOn(now) &&
        habit.reminder?.enabled == true;
  }

  Future<void> _schedule(
    FlutterLocalNotificationsPlugin plugin,
    Habit habit,
    int id,
    DateTime now,
    String language,
  ) async {
    final reminder = habit.reminder!;
    final next = nextHabitReminderOccurrence(
      time: reminder.time,
      now: now,
      doneToday: habit.isDoneOn(now),
    );
    final payload = jsonEncode({
      'type': HabitReminder.payloadType,
      'habitId': habit.id,
    });

    try {
      final l10n = await localizationsFor(language);
      await plugin.zonedSchedule(
        id,
        habit.title,
        _reminderBody(l10n, habit.category),
        tz.TZDateTime.from(next, tz.local),
        _details(l10n),
        androidScheduleMode: await _scheduleMode(plugin),
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    } catch (error) {
      debugPrint('[HabitReminder] gagal menjadwalkan ${habit.id}: $error');
    }
  }

  Future<AndroidScheduleMode> _scheduleMode(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final exact = await android?.canScheduleExactNotifications() ?? false;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  NotificationDetails _details(AppLocalizations l10n) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.habitChannelName,
        channelDescription: l10n.habitChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
      ),
      iOS: DarwinNotificationDetails(
        presentSound: true,
        presentBanner: true,
        presentList: true,
        presentAlert: true,
      ),
    );
  }

  /// Mendaftar ulang kanal yang sudah ada dengan nama untuk [language].
  ///
  /// Id kanal sengaja tetap supaya pengaturan kanal pengguna tidak hilang;
  /// nama dan deskripsi kanal ikut berganti karena id-nya sama.
  @override
  Future<void> refreshChannels({required String language}) async {
    await BaseNotificationPresenter.ensurePluginInitialized();
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final android = _plugin
        ?.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final l10n = await localizationsFor(language);
    await android?.createNotificationChannel(channelFor(l10n));
  }

  Future<void> _initialize(String language) async {
    if (_initialized) return;
    await BaseNotificationPresenter.ensurePluginInitialized();
    await refreshChannels(language: language);
    _initialized = true;
  }

  String _reminderBody(AppLocalizations l10n, HabitCategory category) {
    return switch (category) {
      HabitCategory.prayer => l10n.habitReminderBodyPrayer,
      HabitCategory.worship => l10n.habitReminderBodyWorship,
      HabitCategory.quran => l10n.habitReminderBodyQuran,
      HabitCategory.selfCare => l10n.habitReminderBodySelfCare,
      HabitCategory.learning => l10n.habitReminderBodyLearning,
      HabitCategory.other => l10n.habitReminderBodyOther,
      HabitCategory.exercise => l10n.habitReminderBodyExercise,
      HabitCategory.health => l10n.habitReminderBodyHealth,
      HabitCategory.sleep => l10n.habitReminderBodySleep,
      HabitCategory.family => l10n.habitReminderBodyFamily,
      HabitCategory.work => l10n.habitReminderBodyWork,
      HabitCategory.social => l10n.habitReminderBodySocial,
      HabitCategory.morning => l10n.habitReminderBodyMorning,
      HabitCategory.night => l10n.habitReminderBodyNight,
      HabitCategory.food => l10n.habitReminderBodyFood,
      HabitCategory.finance => l10n.habitReminderBodyFinance,
      HabitCategory.hobby => l10n.habitReminderBodyHobby,
      HabitCategory.household => l10n.habitReminderBodyHousehold,
      HabitCategory.creativity => l10n.habitReminderBodyCreativity,
      HabitCategory.writing => l10n.habitReminderBodyWriting,
      HabitCategory.hygiene => l10n.habitReminderBodyHygiene,
      HabitCategory.reflection => l10n.habitReminderBodyReflection,
      HabitCategory.productivity => l10n.habitReminderBodyProductivity,
      HabitCategory.cooking => l10n.habitReminderBodyCooking,
      HabitCategory.language => l10n.habitReminderBodyLanguage,
    };
  }

  Future<void> _cancelMapped(
    FlutterLocalNotificationsPlugin plugin,
    Iterable<int> ids,
  ) async {
    for (final id in ids.toSet()) {
      try {
        await plugin.cancel(id);
      } catch (error) {
        debugPrint('[HabitReminder] gagal membatalkan $id: $error');
      }
    }
  }

  Map<String, int> _readIds() {
    final raw = _prefs.getString(StorageKeys.habitReminderIds);
    if (raw == null || raw.isEmpty) return {};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is int && entry.value >= _firstId)
            entry.key: entry.value as int,
      };
    } catch (error) {
      debugPrint('[HabitReminder] baca ID gagal: $error');
      return {};
    }
  }

  Future<void> _writeIds(Map<String, int> ids) async {
    await _prefs.setString(StorageKeys.habitReminderIds, jsonEncode(ids));
  }

  int? _allocateId(Iterable<int> existing, Set<int> used) {
    final taken = {...existing, ...used};
    for (var id = _firstId; id <= _lastId; id++) {
      if (!taken.contains(id)) return id;
    }
    return null;
  }
}
