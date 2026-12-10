import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/api_endpoints.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/subscription/data/datasources/subscription_remote_data_source.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';

class MockDioClient extends Mock implements DioClient {}

void main() {
  late MockDioClient mockClient;
  late SubscriptionRemoteDataSourceImpl dataSource;

  setUp(() {
    mockClient = MockDioClient();
    dataSource = SubscriptionRemoteDataSourceImpl(mockClient);
  });

  Response<dynamic> jsonResponse(Object body) => Response<dynamic>(
    requestOptions: RequestOptions(path: ApiEndpoints.subscriptionPlans),
    statusCode: 200,
    data: body,
  );

  group('getPlans', () {
    test('calls the plans endpoint', () async {
      when(() => mockClient.get(ApiEndpoints.subscriptionPlans))
          .thenAnswer((_) async => jsonResponse({'plans': <dynamic>[]}));

      await dataSource.getPlans();

      verify(() => mockClient.get(ApiEndpoints.subscriptionPlans)).called(1);
    });

    test('reads the catalog from the standard `data.plans` envelope', () async {
      // Bentuk response sebenarnya: envelope standar dengan katalog di dalam
      // `data`. Contoh §9.1.3 hanya memperlihatkan isi `data`.
      when(() => mockClient.get(ApiEndpoints.subscriptionPlans)).thenAnswer(
        (_) async => jsonResponse({
          'code': '200',
          'message': 'success',
          'data': {
            'plans': [
              {
                'id': 'free',
                'tier': 'free',
                'displayName': 'Gratis',
                'billingPeriod': '',
              },
              {
                'id': 'pro_yearly',
                'tier': 'pro',
                'displayName': 'Qurafy Pro Tahunan',
                'billingPeriod': 'yearly',
                'productIds': {'play_store': 'qurafy_pro_yearly'},
              },
            ],
          },
        }),
      );

      final plans = await dataSource.getPlans();

      expect(plans, hasLength(2));
      expect(plans.first.displayName, 'Gratis');
      expect(plans.last.billingPeriod, BillingPeriod.yearly);
    });

    test('still accepts plans at the root as a fallback', () async {
      when(() => mockClient.get(ApiEndpoints.subscriptionPlans)).thenAnswer(
        (_) async => jsonResponse({
          'plans': [
            {
              'id': 'free',
              'tier': 'free',
              'displayName': 'Gratis',
              'billingPeriod': '',
            },
          ],
        }),
      );

      final plans = await dataSource.getPlans();

      expect(plans, hasLength(1));
      expect(plans.single.id, 'free');
    });

    test('returns empty list when plans key is absent', () async {
      when(() => mockClient.get(ApiEndpoints.subscriptionPlans)).thenAnswer(
        (_) async => jsonResponse({
          'code': '200',
          'message': 'ok',
          'data': <String, dynamic>{},
        }),
      );

      final plans = await dataSource.getPlans();

      expect(plans, isEmpty);
    });

    test('skips malformed entries instead of throwing', () async {
      when(() => mockClient.get(ApiEndpoints.subscriptionPlans)).thenAnswer(
        (_) async => jsonResponse({
          'code': '200',
          'data': {
            'plans': [
              'bukan objek',
              {'id': 'free', 'tier': 'free', 'displayName': 'Gratis'},
            ],
          },
        }),
      );

      final plans = await dataSource.getPlans();

      expect(plans, hasLength(1));
      expect(plans.single.id, 'free');
    });
  });

  group('getEntitlements', () {
    test('parses newlyUnlocked from the live response', () async {
      when(() => mockClient.get(ApiEndpoints.entitlements)).thenAnswer(
        (_) async => jsonResponse({
          'code': '200',
          'data': {
            'tier': 'pro',
            'status': 'active',
            'newlyUnlocked': ['first_pro_member'],
          },
        }),
      );

      final model = await dataSource.getEntitlements();

      expect(model.tier, SubscriptionTier.pro);
      expect(model.newlyUnlocked, ['first_pro_member']);
    });

    test('newlyUnlocked defaults to empty', () async {
      when(() => mockClient.get(ApiEndpoints.entitlements)).thenAnswer(
        (_) async => jsonResponse({
          'data': {'tier': 'free', 'status': 'none'},
        }),
      );

      final model = await dataSource.getEntitlements();

      expect(model.newlyUnlocked, isEmpty);
    });
  });

  group('acknowledgeEntitlementTrophies', () {
    test('posts every received code, including unknown ones', () async {
      when(
        () => mockClient.post(
          ApiEndpoints.entitlementsAcknowledge,
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => jsonResponse({'code': '200'}));

      await dataSource.acknowledgeEntitlementTrophies([
        'first_pro_member',
        'mystery_code',
      ]);

      final body =
          verify(
                () => mockClient.post(
                  ApiEndpoints.entitlementsAcknowledge,
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(body, {
        'codes': ['first_pro_member', 'mystery_code'],
      });
    });
  });

  group('verifyPurchase', () {
    test('posts the Play Store receipt and maps the entitlement', () async {
      when(
        () => mockClient.post(
          ApiEndpoints.subscriptionVerify,
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse({
          'code': '200',
          'data': {
            'tier': 'pro',
            'status': 'active',
            'features': ['weekly_recap'],
            'newlyUnlocked': ['first_pro_member'],
          },
        }),
      );

      final entitlement = await dataSource.verifyPurchase(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      );

      expect(entitlement.entitlements.tier, SubscriptionTier.pro);
      expect(entitlement.newlyUnlocked, ['first_pro_member']);
      final body =
          verify(
                () => mockClient.post(
                  ApiEndpoints.subscriptionVerify,
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(body['provider'], 'play_store');
      expect(body['productId'], 'qurafy_pro_monthly');
      expect(body['purchaseToken'], 'token-1');
      expect(body['transactionId'], 'order-1');
    });

    test('omits transactionId when the store does not provide one', () async {
      when(
        () => mockClient.post(
          ApiEndpoints.subscriptionVerify,
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse({
          'data': {'tier': 'pro', 'status': 'active'},
        }),
      );

      await dataSource.verifyPurchase(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'token-1',
      );

      final body =
          verify(
                () => mockClient.post(
                  ApiEndpoints.subscriptionVerify,
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(body.containsKey('transactionId'), isFalse);
    });
  });
  group('getHistory', () {
    test('reads entries from the standard envelope', () async {
      when(
        () => mockClient.get(
          ApiEndpoints.subscriptionHistory,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse({
          'data': {
            'entries': [
              {
                'type': 'renewal',
                'productId': 'qurafy_pro_yearly',
                'occurredAt': '2026-12-01T10:00:00Z',
                'status': 'active',
                'environment': 'production',
              },
              {
                'type': 'purchase',
                'productId': 'qurafy_pro_monthly',
                'occurredAt': '2026-11-01T10:00:00Z',
              },
              {'type': 'purchase', 'productId': 'rusak'},
            ],
          },
        }),
      );

      final entries = await dataSource.getHistory();

      expect(entries, hasLength(2));
      expect(entries.first.productId, 'qurafy_pro_yearly');
      expect(entries.first.environment, 'production');
      expect(entries.last.productId, 'qurafy_pro_monthly');
    });

    test('asks for the requested page size', () async {
      when(
        () => mockClient.get(
          ApiEndpoints.subscriptionHistory,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse({
          'data': {'entries': []},
        }),
      );

      await dataSource.getHistory(limit: 5);

      final query =
          verify(
                () => mockClient.get(
                  ApiEndpoints.subscriptionHistory,
                  queryParameters: captureAny(named: 'queryParameters'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(query['limit'], 5);
    });
  });
}
