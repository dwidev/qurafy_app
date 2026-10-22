import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/data/models/subscription_plan_model.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';

/// Payload apa adanya dari `docs/api-contract.md` §9.1.3. Endpoint ini **tidak**
/// membungkus response dengan `code`/`message`/`data`, jadi test memakai bentuk
/// aslinya agar perbedaan itu tertangkap.
Map<String, dynamic> contractPayload() => {
  'plans': [
    {
      'id': 'free',
      'tier': 'free',
      'displayName': 'Gratis',
      'billingPeriod': '',
      'features': <dynamic>[],
      'featureItems': [
        {'title': 'Baca mushaf & audio qari', 'subtitle': 'Seluruh qari'},
        {'title': 'Khatam tracker', 'subtitle': 'Satu rencana aktif'},
      ],
      'sortOrder': 0,
      'highlighted': false,
    },
    {
      'id': 'pro_monthly',
      'tier': 'pro',
      'displayName': 'Qurafy Pro Bulanan',
      'billingPeriod': 'monthly',
      'productIds': {
        'play_store': 'qurafy_pro_monthly',
        'app_store': 'qurafy.pro.monthly',
      },
      'features': ['analytics_history', 'archive_export'],
      'featureItems': [
        {'title': 'Jeda tanpa batas', 'subtitle': 'Durasi bebas'},
      ],
      'sortOrder': 1,
      'highlighted': false,
    },
    {
      'id': 'pro_yearly',
      'tier': 'pro',
      'displayName': 'Qurafy Pro Tahunan',
      'billingPeriod': 'yearly',
      'productIds': {
        'play_store': 'qurafy_pro_yearly',
        'app_store': 'qurafy.pro.yearly',
      },
      'features': ['analytics_history', 'archive_export'],
      'featureItems': [
        {'title': 'Jeda tanpa batas', 'subtitle': 'Durasi bebas'},
      ],
      'sortOrder': 2,
      'highlighted': true,
    },
  ],
};

void main() {
  group('SubscriptionPlanModel.fromJson', () {
    test('parses the catalog payload from the API contract', () {
      final plans = (contractPayload()['plans'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(SubscriptionPlanModel.fromJson)
          .toList();

      expect(plans, hasLength(3));

      final free = plans[0];
      expect(free.id, 'free');
      expect(free.displayName, 'Gratis');
      expect(free.billingPeriod, BillingPeriod.none);
      expect(free.isFree, isTrue);
      expect(free.isPurchasable, isFalse);
      expect(free.playStoreProductId, isNull);
      expect(free.featureItems, hasLength(2));
      expect(free.featureItems.first.title, 'Baca mushaf & audio qari');

      final monthly = plans[1];
      expect(monthly.billingPeriod, BillingPeriod.monthly);
      expect(monthly.isFree, isFalse);
      expect(monthly.isPurchasable, isTrue);
      expect(monthly.playStoreProductId, 'qurafy_pro_monthly');
      expect(monthly.appStoreProductId, 'qurafy.pro.monthly');
      expect(monthly.features, ['analytics_history', 'archive_export']);
      expect(monthly.highlighted, isFalse);

      final yearly = plans[2];
      expect(yearly.billingPeriod, BillingPeriod.yearly);
      expect(yearly.isYearly, isTrue);
      expect(yearly.highlighted, isTrue);
    });

    test('treats unknown billingPeriod as none', () {
      final plan = SubscriptionPlanModel.fromJson({
        'id': 'pro_lifetime',
        'tier': 'pro',
        'displayName': 'Seumur hidup',
        'billingPeriod': 'lifetime',
      });

      expect(plan.billingPeriod, BillingPeriod.none);
      expect(plan.isYearly, isFalse);
    });

    test('handles missing productIds without claiming purchasable', () {
      final plan = SubscriptionPlanModel.fromJson({
        'id': 'pro_monthly',
        'tier': 'pro',
        'displayName': 'Qurafy Pro Bulanan',
        'billingPeriod': 'monthly',
      });

      expect(plan.productIds, isEmpty);
      expect(plan.playStoreProductId, isNull);
      expect(plan.appStoreProductId, isNull);
      expect(plan.isPurchasable, isFalse);
    });

    test('drops blank product ids so purchasable stays accurate', () {
      final plan = SubscriptionPlanModel.fromJson({
        'id': 'pro_monthly',
        'tier': 'pro',
        'displayName': 'Qurafy Pro Bulanan',
        'billingPeriod': 'monthly',
        'productIds': {'play_store': '  ', 'app_store': 'qurafy.pro.monthly'},
      });

      expect(plan.playStoreProductId, isNull);
      expect(plan.appStoreProductId, 'qurafy.pro.monthly');
      expect(plan.isPurchasable, isTrue);
    });

    test('handles empty featureItems and null subtitle', () {
      final plan = SubscriptionPlanModel.fromJson({
        'id': 'free',
        'tier': 'free',
        'displayName': 'Gratis',
        'billingPeriod': '',
        'features': <dynamic>[],
        'featureItems': <dynamic>[],
        'sortOrder': 0,
      });

      expect(plan.featureItems, isEmpty);
      expect(plan.features, isEmpty);

      final withNullSubtitle = SubscriptionPlanModel.fromJson({
        'id': 'pro_monthly',
        'tier': 'pro',
        'displayName': 'Qurafy Pro Bulanan',
        'featureItems': [
          {'title': 'Jeda tanpa batas', 'subtitle': null},
        ],
      });

      expect(withNullSubtitle.featureItems.single.subtitle, isNull);
    });

    test('treats blank subtitle as absent', () {
      final plan = SubscriptionPlanModel.fromJson({
        'id': 'pro_monthly',
        'tier': 'pro',
        'displayName': 'Qurafy Pro Bulanan',
        'featureItems': [
          {'title': 'Jeda tanpa batas', 'subtitle': '   '},
        ],
      });

      expect(plan.featureItems.single.subtitle, isNull);
    });

    test('accepts sortOrder delivered as num rather than int', () {
      final plan = SubscriptionPlanModel.fromJson({
        'id': 'pro_yearly',
        'tier': 'pro',
        'displayName': 'Qurafy Pro Tahunan',
        'sortOrder': 2.0,
      });

      expect(plan.sortOrder, 2);
    });
  });
}
