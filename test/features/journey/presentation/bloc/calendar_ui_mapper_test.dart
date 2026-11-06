import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import 'package:qurafy_app/features/journey/domain/entities/calendar_month.dart';
import 'package:qurafy_app/features/journey/presentation/bloc/calendar_ui_mapper.dart';

CalendarDayMark _day({
  required DateTime date,
  List<CalendarHabit> habits = const [],
  bool isToday = false,
}) {
  return CalendarDayMark(
    date: date,
    isToday: isToday,
    schedules: const [],
    habits: habits,
    totals: CalendarTotals.zero,
  );
}

CalendarHabit _habit({bool done = true}) {
  return CalendarHabit(
    id: done ? 'habit-done' : 'habit-progress',
    title: 'Tilawah',
    iconKey: 'bookOpen',
    mode: 'increment',
    value: done ? 5 : 2,
    target: 5,
    status: done ? 'done' : 'inProgress',
  );
}

void main() {
  group('CalendarUiMapper.dayState dengan habit', () {
    test('hari tanpa schedule & habit di masa lalu tetap missed', () {
      final day = _day(date: DateTime(2026, 9, 1));

      expect(CalendarUiMapper.dayState(day), CalendarDayState.missed);
    });

    test('hari hanya berisi habit tuntas menjadi completed', () {
      final day = _day(
        date: DateTime(2026, 9, 1),
        habits: [_habit(), _habit()],
      );

      expect(CalendarUiMapper.dayState(day), CalendarDayState.completed);
    });

    test('hari hanya berisi habit berjalan menjadi partial, bukan missed', () {
      final day = _day(
        date: DateTime(2026, 9, 1),
        habits: [_habit(done: false)],
      );

      expect(CalendarUiMapper.dayState(day), CalendarDayState.partial);
    });

    test('habit pending (value 0) tidak mengubah status hari', () {
      final day = _day(
        date: DateTime(2026, 9, 1),
        habits: [
          const CalendarHabit(
            id: 'habit-pending',
            title: 'Olahraga',
            iconKey: 'activity',
            mode: 'done',
            value: 0,
            status: 'pending',
          ),
        ],
      );

      expect(CalendarUiMapper.dayState(day), CalendarDayState.missed);
    });
  });

  group('CalendarUiMapper.buildWeeks', () {
    test('habit saja sudah dihitung sebagai aktivitas hari', () {
      final month = DateTime(2026, 9);
      final data = CalendarMonth(
        from: DateTime(2026, 9, 1),
        to: DateTime(2026, 9, 30),
        timezone: 'Asia/Jakarta',
        days: [
          _day(date: DateTime(2026, 9, 10), habits: [_habit()]),
        ],
      );

      final cells = CalendarUiMapper.buildWeeks(month, data).expand((w) => w);
      final day = cells.firstWhere(
        (cell) => cell.isCurrentMonth && cell.dayNumber == 10,
      );

      expect(day.hasActivity, isTrue);
      expect(day.state, CalendarDayState.completed);
    });

    test('habit pending saja bukan aktivitas', () {
      final month = DateTime(2026, 9);
      final data = CalendarMonth(
        from: DateTime(2026, 9, 1),
        to: DateTime(2026, 9, 30),
        timezone: 'Asia/Jakarta',
        days: [
          _day(
            date: DateTime(2026, 9, 10),
            habits: [_habit(done: false).applyEntryValue(0)],
          ),
        ],
      );

      final cells = CalendarUiMapper.buildWeeks(month, data).expand((w) => w);
      final day = cells.firstWhere(
        (cell) => cell.isCurrentMonth && cell.dayNumber == 10,
      );

      expect(day.hasActivity, isFalse);
    });
  });

  group('CalendarUiMapper.applyHabitEntry', () {
    test('nilai entry memperbarui status hari dan strip minggu', () {
      final date = DateTime(2026, 9, 10);
      final day = CalendarDay(
        date: date,
        timezone: 'Asia/Jakarta',
        schedules: const [],
        total: 0,
        completed: 0,
        remaining: 0,
        missed: 0,
        groupMemberCount: 0,
        groupDailyTargetPages: 0,
        plans: const [],
        habits: [_habit(done: false).applyEntryValue(2)],
        totals: CalendarTotals.zero,
      );
      final month = CalendarMonth(
        from: DateTime(2026, 9, 1),
        to: DateTime(2026, 9, 30),
        timezone: 'Asia/Jakarta',
        days: [
          CalendarDayMark(
            date: date,
            isToday: false,
            schedules: const [],
            habits: day.habits,
            totals: CalendarTotals.zero,
          ),
        ],
      );
      final week = CalendarWeek(
        weekStart: DateTime(2026, 9, 7),
        weekEnd: DateTime(2026, 9, 13),
        timezone: 'Asia/Jakarta',
        days: [
          CalendarWeekDay(
            date: date,
            dayName: 'Kam',
            isToday: false,
            hasContent: true,
            systems: const [CalendarSystem.habit],
          ),
        ],
      );

      final updatedDay = CalendarUiMapper.applyHabitEntryToDay(
        day,
        habitId: 'habit-progress',
        value: 5,
      );
      final updatedMonth = CalendarUiMapper.applyHabitEntryToMonth(
        month,
        date: date,
        habitId: 'habit-progress',
        value: 5,
      );
      final updatedWeek = CalendarUiMapper.applyDayToWeek(week, updatedDay);

      expect(updatedDay.habits.single.isDone, isTrue);
      expect(updatedMonth.days.single.habits.single.value, 5);
      expect(updatedWeek.days.single.hasContent, isTrue);
      expect(updatedWeek.days.single.systems, [CalendarSystem.habit]);

      final clearedDay = CalendarUiMapper.applyHabitEntryToDay(
        updatedDay,
        habitId: 'habit-progress',
        value: 0,
      );
      final clearedWeek = CalendarUiMapper.applyDayToWeek(week, clearedDay);

      expect(clearedDay.habits.single.isPending, isTrue);
      expect(clearedWeek.days.single.hasContent, isFalse);
      expect(clearedWeek.days.single.systems, isEmpty);
    });
  });
}
