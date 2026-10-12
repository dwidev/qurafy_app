import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';

void main() {
  group('KhatamPlan status turunan `upcoming` (§3.2)', () {
    KhatamPlan planWithStatus(String status) => KhatamPlan(
      id: 'plan-1',
      status: status,
    );

    test('`upcoming` dianggap aktif (menempati slot aktif)', () {
      final plan = planWithStatus('upcoming');
      expect(plan.isUpcoming, isTrue);
      expect(plan.isActive, isTrue);
      expect(plan.isCompleted, isFalse);
    });

    test('`active` tetap aktif', () {
      final plan = planWithStatus('active');
      expect(plan.isUpcoming, isFalse);
      expect(plan.isActive, isTrue);
    });

    test('`completed` tidak aktif dan tidak upcoming', () {
      final plan = planWithStatus('completed');
      expect(plan.isUpcoming, isFalse);
      expect(plan.isActive, isFalse);
      expect(plan.isCompleted, isTrue);
    });

    test('`cancelled` tidak aktif dan tidak upcoming', () {
      final plan = planWithStatus('cancelled');
      expect(plan.isUpcoming, isFalse);
      expect(plan.isActive, isFalse);
      expect(plan.isCompleted, isFalse);
    });
  });
}
