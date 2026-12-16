import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_plan_model.dart';

void main() {
  group('KhatamPlanModel excluded days', () {
    test('membaca excludedDays dan excludedRanges dari JSON', () {
      final plan = KhatamPlanModel.fromJson({
        'id': 'p1',
        'startDate': '2026-12-01',
        'targetDate': '2026-12-30',
        'excludedDays': ['2026-12-12', '2026-12-13'],
        'excludedRanges': [
          {'id': 'r1', 'startDate': '2026-12-12', 'endDate': '2026-12-18'},
        ],
      });

      expect(plan.excludedDays, contains('2026-12-12'));
      expect(plan.excludedRanges, hasLength(1));
      expect(plan.isExcludedOn(DateTime(2026, 12, 15)), isTrue);
      expect(plan.isExcludedOn(DateTime(2026, 12, 20)), isFalse);
    });

    test('mengabaikan rentang tanpa tanggal valid', () {
      final plan = KhatamPlanModel.fromJson({
        'id': 'p1',
        'excludedRanges': [
          {'id': 'bad', 'startDate': null, 'endDate': '2026-12-18'},
        ],
      });

      expect(plan.excludedRanges, isEmpty);
    });

    test('activeExcludedRange melewati rentang yang sudah selesai', () {
      final plan = KhatamPlanModel.fromJson({
        'id': 'p1',
        'excludedRanges': [
          {'id': 'old', 'startDate': '2026-01-01', 'endDate': '2026-01-05'},
          {'id': 'now', 'startDate': '2026-12-12', 'endDate': '2026-12-18'},
        ],
      });

      expect(plan.activeExcludedRange(DateTime(2026, 12, 16))?.id, 'now');
      expect(plan.activeExcludedRange(DateTime(2026, 12, 30)), isNull);
    });
  });
}
