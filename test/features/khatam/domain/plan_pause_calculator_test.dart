import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/domain/utils/plan_pause_calculator.dart';

void main() {
  group('PlanPauseCalculator.pauseLengthInDays', () {
    test('rentang inklusif dihitung termasuk hari pertama', () {
      final length = PlanPauseCalculator.pauseLengthInDays(
        startDate: DateTime(2026, 9, 18),
        endDate: DateTime(2026, 9, 20),
      );

      expect(length, 3);
    });

    test('jeda sehari dihitung satu hari', () {
      final length = PlanPauseCalculator.pauseLengthInDays(
        startDate: DateTime(2026, 9, 18),
        endDate: DateTime(2026, 9, 18),
      );

      expect(length, 1);
    });

    test('jam pada tanggal tidak mengubah panjang jeda', () {
      final length = PlanPauseCalculator.pauseLengthInDays(
        startDate: DateTime(2026, 9, 18, 23, 59),
        endDate: DateTime(2026, 9, 20, 0, 1),
      );

      expect(length, 3);
    });

    test('rentang terbalik menghasilkan nol, bukan angka negatif', () {
      final length = PlanPauseCalculator.pauseLengthInDays(
        startDate: DateTime(2026, 9, 20),
        endDate: DateTime(2026, 9, 18),
      );

      expect(length, 0);
    });
  });

  group('PlanPauseCalculator.projectedTargetDate', () {
    test('target bergeser sebesar total hari jeda', () {
      final projected = PlanPauseCalculator.projectedTargetDate(
        targetDate: DateTime(2026, 10, 6),
        totalShiftDays: 3,
      );

      expect(projected, DateTime(2026, 10, 9));
    });

    test('total shift nol mempertahankan tanggal target', () {
      final projected = PlanPauseCalculator.projectedTargetDate(
        targetDate: DateTime(2026, 10, 6),
        totalShiftDays: 0,
      );

      expect(projected, DateTime(2026, 10, 6));
    });

    test('jam pada tanggal target dibuang sebelum pergeseran', () {
      final projected = PlanPauseCalculator.projectedTargetDate(
        targetDate: DateTime(2026, 10, 6, 17, 30),
        totalShiftDays: 1,
      );

      expect(projected, DateTime(2026, 10, 7));
    });

    test('pergeseran melewati batas bulan tetap benar', () {
      final projected = PlanPauseCalculator.projectedTargetDate(
        targetDate: DateTime(2026, 9, 30),
        totalShiftDays: 3,
      );

      expect(projected, DateTime(2026, 10, 3));
    });
  });
}
