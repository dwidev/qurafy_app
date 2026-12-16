import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_period.dart';
import 'package:qurafy_app/features/haid/domain/haid_cycle_calendar.dart';

void main() {
  group('HaidCycleCalendar', () {
    final today = DateTime(2026, 12, 15, 9, 30);
    final history = [
      HaidPeriod(
        id: '1',
        startedOn: DateTime(2026, 11, 7),
        endedOn: DateTime(2026, 11, 12),
      ),
      HaidPeriod(
        id: '2',
        startedOn: DateTime(2026, 12, 5),
        endedOn: DateTime(2026, 12, 10),
      ),
    ];

    test('classifyDay distinguishes logged, predicted, and normal days', () {
      final predicted = DateTime(2027, 1, 2);

      expect(
        HaidCycleCalendar.classifyDay(
          day: DateTime(2026, 12, 7),
          today: today,
          history: history,
          isActive: false,
          activeStart: null,
          predictedNextStart: predicted,
          averagePeriodDays: 6,
        ),
        HaidDayKind.loggedPeriod,
      );

      expect(
        HaidCycleCalendar.classifyDay(
          day: DateTime(2027, 1, 4),
          today: today,
          history: history,
          isActive: false,
          activeStart: null,
          predictedNextStart: predicted,
          averagePeriodDays: 6,
        ),
        HaidDayKind.predictedPeriod,
      );

      expect(
        HaidCycleCalendar.classifyDay(
          day: DateTime(2026, 12, 15),
          today: today,
          history: history,
          isActive: false,
          activeStart: null,
          predictedNextStart: predicted,
          averagePeriodDays: 6,
        ),
        HaidDayKind.normal,
      );
    });

    test(
      'classifyDay prioritizes active period and hides prediction while active',
      () {
        expect(
          HaidCycleCalendar.classifyDay(
            day: DateTime(2026, 12, 15),
            today: today,
            history: history,
            isActive: true,
            activeStart: DateTime(2026, 12, 14),
            predictedNextStart: DateTime(2026, 12, 20),
            averagePeriodDays: 6,
          ),
          HaidDayKind.activePeriod,
        );

        expect(
          HaidCycleCalendar.classifyDay(
            day: DateTime(2026, 12, 21),
            today: today,
            history: history,
            isActive: true,
            activeStart: DateTime(2026, 12, 14),
            predictedNextStart: DateTime(2026, 12, 20),
            averagePeriodDays: 6,
          ),
          HaidDayKind.normal,
        );
      },
    );

    test('buildMonthGrid aligns Monday-first weeks and marks today', () {
      final cells = HaidCycleCalendar.buildMonthGrid(
        year: 2026,
        month: 12,
        today: today,
        history: history,
        isActive: false,
        activeStart: null,
        predictedNextStart: DateTime(2027, 1, 2),
        averagePeriodDays: 6,
      );

      expect(cells.length % 7, 0);
      expect(cells.first.date, isNull);
      expect(cells[1].date, DateTime(2026, 12, 1));

      final todayCells = cells.where((c) => c.isToday).toList();
      expect(todayCells, hasLength(1));
      expect(todayCells.single.date, DateTime(2026, 12, 15));

      final loggedCells = cells
          .where((c) => c.kind == HaidDayKind.loggedPeriod)
          .toList();
      expect(loggedCells, hasLength(6));
    });

    test('cycleIntervals computes days between consecutive starts', () {
      expect(HaidCycleCalendar.cycleIntervals(const []), isEmpty);
      expect(HaidCycleCalendar.cycleIntervals(history), [null, 28]);
    });

    test('shiftMonth crosses year boundaries accurately', () {
      expect(
        HaidCycleCalendar.shiftMonth(DateTime(2026, 12, 1), 1),
        DateTime(2027, 1, 1),
      );
      expect(
        HaidCycleCalendar.shiftMonth(DateTime(2026, 1, 1), -1),
        DateTime(2025, 12, 1),
      );
    });
  });
}
