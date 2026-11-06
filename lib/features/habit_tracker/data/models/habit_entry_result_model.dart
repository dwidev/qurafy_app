import '../../domain/entities/habit_entry_result.dart';

class HabitEntryResultModel extends HabitEntryResult {
  const HabitEntryResultModel({
    required super.id,
    required super.date,
    required super.value,
    required super.done,
    required super.streak,
  });

  factory HabitEntryResultModel.fromJson(Map<String, dynamic> json) {
    return HabitEntryResultModel(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      value: (json['value'] as num?)?.toInt() ?? 0,
      done: json['done'] as bool? ?? false,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
    );
  }
}
