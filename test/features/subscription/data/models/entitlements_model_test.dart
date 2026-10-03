import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/data/models/entitlements_model.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';

void main() {
  group('EntitlementsModel.fromJson', () {
    test('parses pro tier with active status and features', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'pro',
        'status': 'active',
        'expiresAt': '2027-01-01T00:00:00Z',
        'cancelAtPeriodEnd': false,
        'features': ['analytics_history', 'archive_export'],
      });

      expect(model.tier, SubscriptionTier.pro);
      expect(model.status, SubscriptionStatus.active);
      expect(model.expiresAt, DateTime.utc(2027, 1, 1));
      expect(model.cancelAtPeriodEnd, false);
      expect(model.features, ['analytics_history', 'archive_export']);
      expect(model.isPro, true);
      expect(model.hasFeature('analytics_history'), true);
      expect(model.hasFeature('archive_share'), false);
    });

    test('parses free tier with null expiresAt and empty features', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'free',
        'status': 'none',
        'expiresAt': null,
        'cancelAtPeriodEnd': false,
        'features': <String>[],
      });

      expect(model.tier, SubscriptionTier.free);
      expect(model.status, SubscriptionStatus.none);
      expect(model.expiresAt, isNull);
      expect(model.features, isEmpty);
      expect(model.isPro, false);
      expect(model.hasFeature('analytics_history'), false);
    });

    test('parses all subscription statuses', () {
      const statuses = {
        'none': SubscriptionStatus.none,
        'active': SubscriptionStatus.active,
        'grace': SubscriptionStatus.grace,
        'expired': SubscriptionStatus.expired,
        'refunded': SubscriptionStatus.refunded,
        'revoked': SubscriptionStatus.revoked,
      };

      for (final entry in statuses.entries) {
        final model = EntitlementsModel.fromJson({'status': entry.key});
        expect(model.status, entry.value, reason: 'status ${entry.key}');
      }
    });

    test('unknown status falls back to none', () {
      final model = EntitlementsModel.fromJson({'status': 'weird_value'});
      expect(model.status, SubscriptionStatus.none);
    });

    test('missing fields fall back to free defaults', () {
      final model = EntitlementsModel.fromJson(const {});

      expect(model.tier, SubscriptionTier.free);
      expect(model.status, SubscriptionStatus.none);
      expect(model.expiresAt, isNull);
      expect(model.cancelAtPeriodEnd, false);
      expect(model.features, isEmpty);
    });

    test('invalid expiresAt string yields null instead of throwing', () {
      final model = EntitlementsModel.fromJson({'expiresAt': 'not-a-date'});
      expect(model.expiresAt, isNull);
    });

    test('freeDefault constant is free with no features', () {
      expect(EntitlementsModel.freeDefault.tier, SubscriptionTier.free);
      expect(EntitlementsModel.freeDefault.status, SubscriptionStatus.none);
      expect(EntitlementsModel.freeDefault.features, isEmpty);
      expect(EntitlementsModel.freeDefault.isPro, false);
    });
  });

  group('Entitlement.hasFeature', () {
    test('returns false for pro tier without the key', () {
      const entitlement = Entitlement(
        tier: SubscriptionTier.pro,
        status: SubscriptionStatus.active,
        features: ['archive_export'],
      );
      expect(entitlement.hasFeature('weekly_recap'), false);
    });

    test('returns true for pro tier with the key', () {
      const entitlement = Entitlement(
        tier: SubscriptionTier.pro,
        status: SubscriptionStatus.active,
        features: ['weekly_recap'],
      );
      expect(entitlement.hasFeature('weekly_recap'), true);
    });

    test('returns false for free tier even if key present', () {
      const entitlement = Entitlement(
        tier: SubscriptionTier.free,
        status: SubscriptionStatus.none,
        features: ['weekly_recap'],
      );
      expect(entitlement.hasFeature('weekly_recap'), false);
    });
  });
}
