import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/weekly_recap/domain/entities/weekly_recap_helpers.dart';

void main() {
  group('isMonday', () {
    test('returns true only for Monday', () {
      expect(isMonday(DateTime(2026, 9, 28)), isTrue);
      expect(isMonday(DateTime(2026, 9, 29)), isFalse);
      expect(isMonday(DateTime(2026, 10, 4)), isFalse);
    });
  });

  group('isWeeklyRecapVisible', () {
    // 2026-09-28 is a Monday; 2026-09-29 is Tuesday.
    test('hidden on Monday before 06:00', () {
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 28, 0, 0)), isFalse);
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 28, 5, 59, 59)), isFalse);
    });

    test('shows on Monday from 06:00', () {
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 28, 6, 0)), isTrue);
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 28, 12, 30)), isTrue);
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 28, 23, 59, 59)), isTrue);
    });

    test('hidden on every other day, any hour', () {
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 29, 6, 0)), isFalse);
      expect(isWeeklyRecapVisible(DateTime(2026, 9, 29, 20, 0)), isFalse);
    });
  });

  group('formatWeekStart', () {
    test('formats as yyyy-MM-dd with zero padding', () {
      expect(formatWeekStart(DateTime(2026, 9, 28)), '2026-09-28');
      expect(formatWeekStart(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });

  group('previousWeekStart', () {
    // 2026-09-28 is a Monday; 2026-10-04 is Sunday of the same week.
    // For any day in that week, the last completed week starts 2026-09-21.
    final cases = <String, DateTime>{
      'Monday returns exactly 7 days back': DateTime(2026, 9, 28),
      'Tuesday': DateTime(2026, 9, 29),
      'Wednesday': DateTime(2026, 9, 30),
      'Thursday': DateTime(2026, 10, 1),
      'Friday': DateTime(2026, 10, 2),
      'Saturday': DateTime(2026, 10, 3),
      'Sunday': DateTime(2026, 10, 4),
    };

    for (final entry in cases.entries) {
      test('${entry.key} → 2026-09-21 (Senin pekan lalu)', () {
        final result = previousWeekStart(entry.value);
        expect(formatWeekStart(result), '2026-09-21');
      });
    }

    test('ignores time-of-day component', () {
      final result = previousWeekStart(DateTime(2026, 9, 29, 23, 59, 59));
      expect(formatWeekStart(result), '2026-09-21');
    });

    test('returns a Monday', () {
      for (var day = 0; day < 14; day++) {
        final result = previousWeekStart(DateTime(2026, 9, 15 + day));
        expect(isMonday(result), isTrue);
      }
    });
  });
}
