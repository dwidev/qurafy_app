import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_reminder.dart';

/// Parser satu elemen `data.habits[]` (`docs/api-contract.md` §12.1).
///
/// Nama field mengikuti kontrak apa adanya; tidak ada alias atau fallback key
/// karangan (`AGENTS.md` §2.6).
class HabitModel extends Habit {
  const HabitModel({
    required super.id,
    required super.title,
    required super.iconKey,
    super.category,
    super.mode,
    super.scheduleLabel,
    super.reminder,
    super.target,
    super.targetUnit,
    super.isPinned,
    super.source,
    super.status,
    super.streak,
    super.doneToday,
    super.startDate,
    super.completedDates,
    super.progressPerDay,
  });

  factory HabitModel.fromJson(Map<String, dynamic> json) {
    final mode = _mode(json['mode']);
    final entries = <String, int>{};
    final rawEntries = json['entries'];
    if (rawEntries is List) {
      for (final entry in rawEntries) {
        if (entry is! Map<String, dynamic>) continue;
        final date = entry['date'] as String?;
        if (date == null) continue;
        entries[date] = _toInt(entry['value']) ?? 0;
      }
    }

    // `done` menyimpan tanggal selesai; `increment` menyimpan hitungan.
    // Server menghapus baris bernilai 0, jadi tidak ada entri nol palsu.
    final completedDates = <String>{
      if (mode == HabitMode.done)
        for (final entry in entries.entries)
          if (entry.value > 0) entry.key,
    };
    final progressPerDay = <String, int>{
      if (mode == HabitMode.increment)
        for (final entry in entries.entries) entry.key: entry.value,
    };
    final reminderTime = HabitReminderTime.tryParse(
      json['reminderTime'] as String?,
    );

    return HabitModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? '',
      category: _category(json['category']),
      mode: mode,
      scheduleLabel: json['scheduleLabel'] as String? ?? '',
      reminder: reminderTime == null
          ? null
          : HabitReminder(
              enabled: json['reminderEnabled'] as bool? ?? false,
              time: reminderTime,
            ),
      target: _toInt(json['target']),
      targetUnit: json['targetUnit'] as String? ?? '',
      isPinned: json['isPinned'] as bool? ?? false,
      source: HabitSource.fromWire(json['source'] as String?),
      status: HabitStatus.fromWire(json['status'] as String?),
      streak: _toInt(json['streak']),
      doneToday: json['doneToday'] as bool?,
      startDate: json['startDate'] as String?,
      completedDates: completedDates,
      progressPerDay: progressPerDay,
    );
  }

  static HabitMode _mode(Object? value) =>
      value == 'increment' ? HabitMode.increment : HabitMode.done;

  static HabitCategory _category(Object? value) {
    final name = value?.toString();
    for (final category in HabitCategory.values) {
      if (category.name == name) return category;
    }
    return HabitCategory.other;
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
