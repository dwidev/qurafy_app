import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/api_endpoints.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/subscription/data/datasources/subscription_remote_data_source.dart';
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
}
