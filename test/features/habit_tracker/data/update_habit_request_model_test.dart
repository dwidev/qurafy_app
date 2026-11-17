import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/data/models/requests/update_habit_request_model.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_reminder.dart';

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

  test('pengingat yang dimatikan tetap mengirim jam', () {
    const habit = Habit(
      id: 'habit-3',
      title: 'Dzikir',
      iconKey: 'heart',
      reminder: HabitReminder(
        enabled: false,
        time: HabitReminderTime(hour: 5, minute: 0),
      ),
    );

    final json = UpdateHabitRequestModel.fromDomain(habit).toJson();

    expect(json['reminderEnabled'], isFalse);
    expect(json['reminderTime'], '05:00');
  });

  test('startDate ikut dikirim saat habit memilikinya', () {
    const habit = Habit(
      id: 'habit-4',
      title: 'Lari pagi',
      iconKey: 'activity',
      startDate: '2026-11-20',
    );

    expect(
      UpdateHabitRequestModel.fromDomain(habit).toJson()['startDate'],
      '2026-11-20',
    );
  });
}
