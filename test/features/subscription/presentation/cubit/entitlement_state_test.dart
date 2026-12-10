import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';

void main() {
  const proEntitlement = Entitlement(
    tier: SubscriptionTier.pro,
    status: SubscriptionStatus.active,
    features: ['analytics_history', 'unlimited_pause'],
  );

  final freshUntil = DateTime.utc(2027, 1, 1);

  group('EntitlementStateEx', () {
    test('isPro is true only for Pro states', () {
      expect(const EntitlementInitial().isPro, isFalse);
      expect(const EntitlementLoading().isPro, isFalse);
      expect(const EntitlementError('err').isPro, isFalse);

      expect(const EntitlementLoaded(Entitlement.free).isPro, isFalse);
      expect(const EntitlementLoaded(proEntitlement).isPro, isTrue);

      expect(
        EntitlementFromCache(Entitlement.free, freshUntil: freshUntil).isPro,
        isFalse,
      );
      expect(
        EntitlementFromCache(proEntitlement, freshUntil: freshUntil).isPro,
        isTrue,
      );

      expect(
        const EntitlementStale(Entitlement.free, 'offline').isPro,
        isFalse,
      );
      expect(const EntitlementStale(proEntitlement, 'offline').isPro, isTrue);
    });

    test('entitlementOrNull returns the carried entitlement or null', () {
      expect(const EntitlementInitial().entitlementOrNull, isNull);
      expect(const EntitlementLoading().entitlementOrNull, isNull);
      // Error tidak membawa data apa pun sejak `fallback` dihapus.
      expect(const EntitlementError('err').entitlementOrNull, isNull);

      expect(
        const EntitlementLoaded(proEntitlement).entitlementOrNull,
        proEntitlement,
      );
      expect(
        EntitlementFromCache(
          proEntitlement,
          freshUntil: freshUntil,
        ).entitlementOrNull,
        proEntitlement,
      );
      expect(
        const EntitlementStale(proEntitlement, 'offline').entitlementOrNull,
        proEntitlement,
      );
    });

    test('hasFeature checks feature permission safely across states', () {
      expect(
        const EntitlementInitial().hasFeature('analytics_history'),
        isFalse,
      );
      expect(
        const EntitlementError('err').hasFeature('analytics_history'),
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
      // Cache dan stale tetap boleh dipakai untuk gating.
      expect(
        EntitlementFromCache(
          proEntitlement,
          freshUntil: freshUntil,
        ).hasFeature('analytics_history'),
        isTrue,
      );
      expect(
        const EntitlementStale(
          proEntitlement,
          'offline',
        ).hasFeature('analytics_history'),
        isTrue,
      );
    });

    test('isFromCache is true for cache and stale states', () {
      expect(const EntitlementLoaded(proEntitlement).isFromCache, isFalse);
      expect(const EntitlementError('err').isFromCache, isFalse);
      expect(
        EntitlementFromCache(
          proEntitlement,
          freshUntil: freshUntil,
        ).isFromCache,
        isTrue,
      );
      expect(
        const EntitlementStale(proEntitlement, 'offline').isFromCache,
        isTrue,
      );
    });
    test('newlyUnlockedOrEmpty only exposes codes from a live response', () {
      expect(
        const EntitlementLoaded(
          proEntitlement,
          newlyUnlocked: ['first_pro_member'],
        ).newlyUnlockedOrEmpty,
        ['first_pro_member'],
      );
      expect(
        const EntitlementLoaded(proEntitlement).newlyUnlockedOrEmpty,
        isEmpty,
      );
      expect(const EntitlementInitial().newlyUnlockedOrEmpty, isEmpty);
      expect(const EntitlementError('err').newlyUnlockedOrEmpty, isEmpty);
      expect(
        EntitlementFromCache(
          proEntitlement,
          freshUntil: freshUntil,
        ).newlyUnlockedOrEmpty,
        isEmpty,
      );
      expect(
        const EntitlementStale(proEntitlement, 'offline').newlyUnlockedOrEmpty,
        isEmpty,
      );
    });
  });
}
