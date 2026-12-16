import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_plan_model.dart';

void main() {
  test('KhatamPlanModel membaca haidPause dan tidak lagi membaca excluded', () {
    final plan = KhatamPlanModel.fromJson({
      'id': 'p-1',
      'userId': 'u-1',
      'name': 'Khatam',
      'startDate': '2026-12-01',
      'targetDate': '2027-01-01',
      'status': 'active',
      'haidPause': {
        'periodId': 'period-1',
        'startedOn': '2026-12-14',
        'expectedEndOn': '2026-12-20',
      },
      'excludedDays': 5,
      'excludedRanges': [
        {'id': 'x', 'startDate': '2026-12-14', 'endDate': '2026-12-18'},
      ],
    });

    expect(plan.haidPause?.periodId, 'period-1');
    expect(plan.haidPause?.startedOn, DateTime(2026, 12, 14));
    expect(plan.haidPause?.expectedEndOn, DateTime(2026, 12, 20));
    expect(plan.toJson()['excludedDays'], isNull);
    expect(plan.toJson()['excludedRanges'], isNull);
  });
}
