import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';

void main() {
  const proEntitlement = Entitlement(
    tier: SubscriptionTier.pro,
    status: SubscriptionStatus.active,
    features: ['analytics_history', 'unlimited_pause'],
  );

  group('EntitlementStateEx', () {
    test('isPro returns true only when state is loaded with pro tier', () {
      expect(const EntitlementInitial().isPro, isFalse);
      expect(const EntitlementLoading().isPro, isFalse);
      expect(const EntitlementError('err').isPro, isFalse);
      expect(const EntitlementLoaded(Entitlement.free).isPro, isFalse);
      expect(const EntitlementLoaded(proEntitlement).isPro, isTrue);
    });

    test('entitlementOrNull returns active, fallback, or null', () {
      expect(const EntitlementInitial().entitlementOrNull, isNull);
      expect(const EntitlementLoading().entitlementOrNull, isNull);
      expect(
        const EntitlementLoaded(proEntitlement).entitlementOrNull,
        proEntitlement,
      );
      expect(
        const EntitlementError(
          'err',
          fallback: Entitlement.free,
        ).entitlementOrNull,
        Entitlement.free,
      );
    });

    test('hasFeature checks feature permission safely across states', () {
      expect(
        const EntitlementInitial().hasFeature('analytics_history'),
        isFalse,
      );
      expect(
        const EntitlementLoaded(proEntitlement).hasFeature('analytics_history'),
        isTrue,
      );
      expect(
        const EntitlementLoaded(proEntitlement).hasFeature('unknown_key'),
        isFalse,
      );
      expect(
        const EntitlementLoaded(Entitlement.free)
            .hasFeature('analytics_history'),
        isFalse,
      );
    });
  });
}
