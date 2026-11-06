import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_day.dart';
import 'habit_model.dart';

/// Parser `data.prayers` (`docs/api-contract.md` §12.1).
///
/// Setiap item katalog dipetakan ke [Habit] `isPrayer: true` supaya widget
/// `PrayerChecklist` yang ada bisa merender tanpa cabang tipe baru.
class PrayerChecklistModel extends PrayerChecklist {
  const PrayerChecklistModel({
    required super.date,
    required super.total,
    required super.doneCount,
    required super.items,
  });

  factory PrayerChecklistModel.fromJson(Map<String, dynamic> json) {
    final date = json['date'] as String? ?? '';
    final items = <Habit>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is! Map<String, dynamic>) continue;
        final key = entry['prayerKey'] as String?;
        if (key == null) continue;
        final done = entry['done'] as bool? ?? false;
        items.add(
          Habit(
            id: key,
            title: entry['title'] as String? ?? key,
            iconKey: entry['iconKey'] as String? ?? '',
            category: HabitCategory.prayer,
            isPrayer: true,
            doneToday: done,
            completedDates: done ? {date} : const {},
          ),
        );
      }
    }

    return PrayerChecklistModel(
      date: date,
      total: (json['total'] as num?)?.toInt() ?? 5,
      doneCount: (json['doneCount'] as num?)?.toInt() ?? 0,
      items: items,
    );
  }
}

/// Parser seluruh `data` pada `GET /api/v1/habits`.
class HabitDayModel extends HabitDay {
  const HabitDayModel({required super.prayers, required super.habits});

  factory HabitDayModel.fromJson(Map<String, dynamic> json) {
    final rawPrayers = json['prayers'];
    final rawHabits = json['habits'];

    return HabitDayModel(
      prayers: rawPrayers is Map<String, dynamic>
          ? PrayerChecklistModel.fromJson(rawPrayers)
          : PrayerChecklist.empty,
      habits: [
        if (rawHabits is List)
          for (final entry in rawHabits)
            if (entry is Map<String, dynamic>) HabitModel.fromJson(entry),
      ],
    );
  }
}
