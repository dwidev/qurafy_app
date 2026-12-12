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

    test('parses newlyUnlocked list from the entitlement response', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'pro',
        'status': 'active',
        'newlyUnlocked': ['first_pro_member', 'mystery_code'],
      });

      expect(model.newlyUnlocked, ['first_pro_member', 'mystery_code']);
    });

    test('missing or malformed newlyUnlocked falls back to empty', () {
      expect(EntitlementsModel.fromJson(const {}).newlyUnlocked, isEmpty);
      expect(
        EntitlementsModel.fromJson({
          'newlyUnlocked': ['first_pro_member', 42, null],
        }).newlyUnlocked,
        ['first_pro_member'],
      );
      expect(
        EntitlementsModel.fromJson({'newlyUnlocked': 'oops'}).newlyUnlocked,
        isEmpty,
      );
    });

    test('freeDefault constant is free with no features', () {
      expect(EntitlementsModel.freeDefault.tier, SubscriptionTier.free);
      expect(EntitlementsModel.freeDefault.status, SubscriptionStatus.none);
      expect(EntitlementsModel.freeDefault.features, isEmpty);
      expect(EntitlementsModel.freeDefault.isPro, false);
    });
  });

  group('EntitlementsModel limits (§9.1.1)', () {
    test('parses free limits 5/2/10/1', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'free',
        'limits': {
          'maxDaysPerPause': 5,
          'maxPausesPerPlan': 2,
          'maxTotalShiftDays': 10,
          'maxRemindersPerDay': 1,
        },
      });

      expect(model.limits.maxDaysPerPause, 5);
      expect(model.limits.maxPausesPerPlan, 2);
      expect(model.limits.maxTotalShiftDays, 10);
      expect(model.limits.maxRemindersPerDay, 1);
      expect(model.limits.isPauseUnlimited, false);
    });

    test('pro limits of 0 mean unlimited', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'pro',
        'limits': {
          'maxDaysPerPause': 0,
          'maxPausesPerPlan': 0,
          'maxTotalShiftDays': 0,
          'maxRemindersPerDay': 3,
        },
      });

      expect(model.limits.isPauseUnlimited, true);
      expect(model.limits.maxRemindersPerDay, 3);
    });

    test('missing limits falls back to free defaults', () {
      final model = EntitlementsModel.fromJson({'tier': 'free'});
      expect(model.limits, EntitlementLimits.free);
    });

    test('partial limits fill the missing fields from free defaults', () {
      final model = EntitlementsModel.fromJson({
        'limits': {'maxDaysPerPause': 7},
      });

      expect(model.limits.maxDaysPerPause, 7);
      expect(model.limits.maxPausesPerPlan, 2);
      expect(model.limits.maxTotalShiftDays, 10);
      expect(model.limits.maxRemindersPerDay, 1);
    });

    test('non-integer limit values fall back per field', () {
      final model = EntitlementsModel.fromJson({
        'limits': {'maxDaysPerPause': 'x', 'maxPausesPerPlan': null},
      });

      expect(model.limits.maxDaysPerPause, 5);
      expect(model.limits.maxPausesPerPlan, 2);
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

  group('Entitlement.trialEligible', () {
    test('defaults to true when the server omits the field', () {
      final model = EntitlementsModel.fromJson({'tier': 'pro'});
      expect(model.trialEligible, isTrue);
    });

    test('parses an explicit false', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'pro',
        'trialEligible': false,
      });
      expect(model.trialEligible, isFalse);
    });

    test('survives the cache round trip', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'free',
        'trialEligible': false,
      });
      final restored = EntitlementsModel.fromJson(model.toJson());
      expect(restored.trialEligible, isFalse);
    });
  });
  group('Entitlement.hasPurchases', () {
    test('defaults to true when the server omits the field', () {
      final model = EntitlementsModel.fromJson({'tier': 'pro'});
      expect(model.hasPurchases, isTrue);
    });

    test('parses an explicit false', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'free',
        'hasPurchases': false,
      });
      expect(model.hasPurchases, isFalse);
    });

    test('survives the cache round trip', () {
      final model = EntitlementsModel.fromJson({
        'tier': 'free',
        'hasPurchases': false,
      });
      final restored = EntitlementsModel.fromJson(model.toJson());
      expect(restored.hasPurchases, isFalse);
    });
  });
}
