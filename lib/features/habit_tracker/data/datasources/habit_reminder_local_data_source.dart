import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../domain/entities/habit_reminder.dart';

/// Penyimpanan pengingat habit per perangkat.
///
/// shortcut: field `reminderEnabled`/`reminderTime` belum aktif di backend,
/// jadi pengingat disimpan lokal. Ganti dengan `PATCH /api/v1/habits/:id`
/// begitu backend siap (`docs/habit-reminder.md` §4).
@lazySingleton
class HabitReminderLocalDataSource {
  final SharedPreferences _prefs;

  const HabitReminderLocalDataSource(this._prefs);

  Map<String, HabitReminder> readAll() {
    final raw = _prefs.getString(StorageKeys.habitReminders);
    if (raw == null || raw.isEmpty) return const {};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const {};

      final reminders = <String, HabitReminder>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is! Map<String, dynamic>) continue;
        final time = HabitReminderTime.tryParse(value['time'] as String?);
        if (time == null) continue;
        reminders[entry.key] = HabitReminder(
          enabled: value['enabled'] as bool? ?? false,
          time: time,
        );
      }
      return reminders;
    } catch (error) {
      debugPrint('[HabitReminder] read failed, pakai kosong: $error');
      return const {};
    }
  }

  Future<void> write(String habitId, HabitReminder reminder) async {
    final reminders = Map<String, HabitReminder>.of(readAll())
      ..[habitId] = reminder;
    await _save(reminders);
  }

  Future<void> remove(String habitId) async {
    final reminders = Map<String, HabitReminder>.of(readAll())..remove(habitId);
    await _save(reminders);
  }

  Future<void> _save(Map<String, HabitReminder> reminders) async {
    final encoded = <String, dynamic>{
      for (final entry in reminders.entries)
        entry.key: {
          'enabled': entry.value.enabled,
          'time': entry.value.time.label,
        },
    };
    await _prefs.setString(StorageKeys.habitReminders, jsonEncode(encoded));
  }
}
