import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';

void main() {
  test('habit dengan startDate di masa depan dianggap mendatang', () {
    const habit = Habit(
      id: 'habit-1',
      title: 'Lari pagi',
      iconKey: 'activity',
      startDate: '2026-11-20',
    );

    expect(habit.isUpcomingOn(DateTime(2026, 11, 19)), isTrue);
    expect(habit.isUpcomingOn(DateTime(2026, 11, 20)), isFalse);
    expect(habit.isUpcomingOn(DateTime(2026, 11, 21)), isFalse);
  });

  test('habit tanpa startDate tidak pernah mendatang', () {
    const habit = Habit(id: 'habit-2', title: 'Dzikir', iconKey: 'heart');

    expect(habit.isUpcomingOn(DateTime(2026, 11, 19)), isFalse);
  });

  test('startDate rusak atau kosong tidak pernah mendatang', () {
    for (final raw in <String?>[null, '', 'bukan-tanggal']) {
      final habit = Habit(
        id: 'habit-3',
        title: 'Dzikir',
        iconKey: 'heart',
        startDate: raw,
      );

      expect(
        habit.isUpcomingOn(DateTime(2026, 11, 14)),
        isFalse,
        reason: '$raw',
      );
    }
  });
}
