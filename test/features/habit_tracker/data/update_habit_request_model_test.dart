import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/data/models/requests/update_habit_request_model.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';

void main() {
  test('edit habit mengirim field yang boleh diubah tanpa category/mode', () {
    const habit = Habit(
      id: 'habit-1',
      title: 'Tilawah',
      iconKey: 'bookOpen',
      category: HabitCategory.quran,
      mode: HabitMode.increment,
      scheduleLabel: 'Setelah Subuh',
      target: 5,
      targetUnit: 'halaman',
      isPinned: true,
    );

    final json = UpdateHabitRequestModel.fromDomain(habit).toJson();

    expect(json, {
      'title': 'Tilawah',
      'iconKey': 'bookOpen',
      'scheduleLabel': 'Setelah Subuh',
      'target': 5,
      'targetUnit': 'halaman',
      'isPinned': true,
    });
    expect(json.containsKey('category'), isFalse);
    expect(json.containsKey('mode'), isFalse);
    expect(json.containsKey('reminderEnabled'), isFalse);
    expect(json.containsKey('reminderTime'), isFalse);
  });

  test('habit done tidak mengirim target', () {
    const habit = Habit(
      id: 'habit-2',
      title: 'Dzikir',
      iconKey: 'heart',
      targetUnit: '',
    );

    final json = UpdateHabitRequestModel.fromDomain(habit).toJson();

    expect(json.containsKey('target'), isFalse);
    expect(json.containsKey('targetUnit'), isFalse);
  });
}
