import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/khatam/data/datasources/khatam_remote_data_source.dart';

class MockDioClient extends Mock implements DioClient {}

void main() {
  late MockDioClient mockClient;
  late KhatamRemoteDataSourceImpl dataSource;

  setUp(() {
    mockClient = MockDioClient();
    dataSource = KhatamRemoteDataSourceImpl(mockClient);
  });

  group('KhatamRemoteDataSource In-Memory Caching', () {
    final activePlanResponseData = {
      'data': {
        'plan': {
          'id': 'plan-123',
          'userId': 'user-1',
          'name': 'Ramadhan Challenge',
          'startDate': '2026-09-11',
          'targetDate': '2026-10-11',
          'status': 'active',
          'startPosition': {'page': 1, 'surah': 1, 'verse': 1, 'juz': 1},
        },
        'currentSchedule': {
          'id': 'sch-1',
          'planId': 'plan-123',
          'dayNumber': 1,
          'scheduledDate': '2026-09-11',
          'startPosition': {'page': 1, 'surah': 1, 'verse': 1, 'juz': 1},
          'endPosition': {'page': 10, 'surah': 2, 'verse': 62, 'juz': 1},
          'status': 'today',
        },
      },
    };

    final overviewResponseData = {
      'data': {
        'plan': {
          'id': 'plan-123',
          'name': 'Ramadhan Challenge',
          'startDate': '2026-09-11',
          'targetDate': '2026-10-11',
          'status': 'active',
        },
        'progress': {
          'dayNumber': 1,
          'totalDays': 30,
          'percentCompleted': 0,
          'daysRemaining': 29,
          'streak': 0,
          'exactDaysDone': 0,
        },
        'today': {
          'id': 'sch-1',
          'dayNumber': 1,
          'scheduledDate': '2026-09-11',
          'startPosition': {'page': 1, 'surah': 1, 'verse': 1, 'juz': 1},
          'endPosition': {'page': 10, 'surah': 2, 'verse': 62, 'juz': 1},
          'status': 'today',
        },
        'schedules': [],
        'consistency': [],
      },
    };

    test(
      'getActivePlan hits active plan API only once and does NOT call overview',
      () async {
        when(() => mockClient.get('/api/v1/tracker/khatam/plans/active'))
            .thenAnswer(
              (_) async => Response(
                data: activePlanResponseData,
                statusCode: 200,
                requestOptions: RequestOptions(
                  path: '/api/v1/tracker/khatam/plans/active',
                ),
              ),
            );

        // First call (e.g. from Dashboard Home)
        final result1 = await dataSource.getActivePlan();
        expect(result1, isNotNull);
        expect(result1!.plan.id, 'plan-123');

        // Second call (e.g. when user navigates to another tab and back)
        final result2 = await dataSource.getActivePlan();
        expect(result2, isNotNull);
        expect(result2!.plan.id, 'plan-123');

        // DioClient should have been called only once for active plan endpoint and NEVER for overview
        verify(() => mockClient.get('/api/v1/tracker/khatam/plans/active'))
            .called(1);
        verifyNever(
          () =>
              mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
        );
      },
    );

    test(
      'getPlanOverview with forceRefresh: true hits overview endpoint again',
      () async {
        when(
          () =>
              mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
        ).thenAnswer(
          (_) async => Response(
            data: overviewResponseData,
            statusCode: 200,
            requestOptions: RequestOptions(
              path: '/api/v1/tracker/khatam/plans/plan-123/overview',
            ),
          ),
        );

        // First call (Khatam Plan page initial visit)
        await dataSource.getPlanOverview('plan-123');

        // Second call (Khatam Plan page revisit without forceRefresh)
        await dataSource.getPlanOverview('plan-123', forceRefresh: false);
        verify(
          () =>
              mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
        ).called(1);

        // Third call (Khatam Plan page pull-to-refresh with forceRefresh: true)
        await dataSource.getPlanOverview('plan-123', forceRefresh: true);
        verify(
          () =>
              mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
        ).called(2);
      },
    );

    test(
      'clearCache resets in-memory cache so next call hits API again',
      () async {
        when(() => mockClient.get('/api/v1/tracker/khatam/plans/active'))
            .thenAnswer(
              (_) async => Response(
                data: activePlanResponseData,
                statusCode: 200,
                requestOptions: RequestOptions(
                  path: '/api/v1/tracker/khatam/plans/active',
                ),
              ),
            );

        // First call
        await dataSource.getActivePlan();

        // Invalidate cache
        dataSource.clearCache();

        // Second call after clearCache
        await dataSource.getActivePlan();

        verify(() => mockClient.get('/api/v1/tracker/khatam/plans/active'))
            .called(2);
      },
    );
  });
}
