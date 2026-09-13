import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/khatam/data/datasources/khatam_remote_data_source.dart';
import 'package:qurafy_app/features/khatam/data/repositories/khatam_repository_impl.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';

class MockDioClient extends Mock implements DioClient {}

void main() {
  late MockDioClient mockClient;
  late KhatamRemoteDataSourceImpl dataSource;
  late KhatamRepositoryImpl repository;

  setUp(() {
    mockClient = MockDioClient();
    dataSource = KhatamRemoteDataSourceImpl(mockClient);
    repository = KhatamRepositoryImpl(dataSource);
  });

  group('KhatamRepository In-Memory Caching', () {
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
        'progress': {
          'dayNumber': 1,
          'totalDays': 30,
          'percentCompleted': 0,
          'daysRemaining': 29,
          'streak': 0,
          'exactDaysDone': 0,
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
        'schedules': [
          {
            'id': 'sch-1',
            'planId': 'plan-123',
            'dayNumber': 1,
            'scheduledDate': '2026-09-11',
            'startPosition': {'page': 1, 'surah': 1, 'verse': 1, 'juz': 1},
            'endPosition': {'page': 10, 'surah': 2, 'verse': 62, 'juz': 1},
            'status': 'today',
          },
          {
            'id': 'sch-2',
            'planId': 'plan-123',
            'dayNumber': 2,
            'scheduledDate': '2026-09-12',
            'startPosition': {'page': 11, 'surah': 2, 'verse': 63, 'juz': 1},
            'endPosition': {'page': 20, 'surah': 2, 'verse': 141, 'juz': 1},
            'status': null,
          },
        ],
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
        final result1 = await repository.getActivePlan();
        expect(result1, isNotNull);
        expect(result1!.plan.id, 'plan-123');

        // Second call (e.g. when user navigates to another tab and back)
        final result2 = await repository.getActivePlan();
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
        await repository.getPlanOverview('plan-123');

        // Second call (Khatam Plan page revisit without forceRefresh)
        await repository.getPlanOverview('plan-123', forceRefresh: false);
        verify(
          () =>
              mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
        ).called(1);

        // Third call (Khatam Plan page pull-to-refresh with forceRefresh: true)
        await repository.getPlanOverview('plan-123', forceRefresh: true);
        verify(
          () =>
              mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
        ).called(1);
      },
    );

    test('completeSchedule updates cached overview and active plan in-place without losing timeline', () async {
      when(
        () => mockClient.get('/api/v1/tracker/khatam/plans/plan-123/overview'),
      ).thenAnswer(
        (_) async => Response(
          data: overviewResponseData,
          statusCode: 200,
          requestOptions: RequestOptions(
            path: '/api/v1/tracker/khatam/plans/plan-123/overview',
          ),
        ),
      );

      // Load overview first
      final initialOverview = await repository.getPlanOverview('plan-123');
      expect(initialOverview.schedules.length, 2);
      expect(initialOverview.schedules.first.status, 'today');

      // Mock complete response
      final completeResponse = {
        'code': '200',
        'message': 'Success complete reading schedule',
        'data': {
          'scheduleId': 'sch-1',
          'status': 'completed',
          'isPlanCompleted': false,
          'progress': {
            'dayNumber': 1,
            'totalDays': 30,
            'percentCompleted': 3.3,
            'daysRemaining': 29,
            'streak': 1,
            'exactDaysDone': 1,
          },
        },
      };

      when(
        () => mockClient.post(
          '/api/v1/tracker/khatam/schedules/sch-1/complete',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: completeResponse,
          statusCode: 200,
          requestOptions: RequestOptions(
            path: '/api/v1/tracker/khatam/schedules/sch-1/complete',
          ),
        ),
      );

      // Complete schedule
      final result = await repository.completeSchedule(
        const CompleteScheduleParams(
          scheduleId: 'sch-1',
          endPosition: ReadingPosition(page: 10),
          endedAt: '2026-09-11T12:00:00Z',
          durationSeconds: 900,
        ),
      );

      expect(result.scheduleId, 'sch-1');
      expect(result.status, 'completed');

      // Check cache in memory: overview still has 2 schedules, and first schedule is completed
      final cachedOverview = await repository.getPlanOverview(
        'plan-123',
        forceRefresh: false,
      );
      expect(cachedOverview.schedules.length, 2);
      expect(cachedOverview.schedules.first.status, 'completed');
      expect(cachedOverview.exactDaysDone, 1);
    });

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
        await repository.getActivePlan();

        // Invalidate cache
        repository.clearCache();

        // Second call after clearCache
        await repository.getActivePlan();

        verify(() => mockClient.get('/api/v1/tracker/khatam/plans/active'))
            .called(2);
      },
    );
  });
}
