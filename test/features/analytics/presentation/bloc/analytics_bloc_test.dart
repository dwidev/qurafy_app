import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_comparison.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_data.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_speed_insight.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_summary.dart';
import 'package:qurafy_app/features/analytics/domain/entities/monthly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/entities/weekly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/get_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_event.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_state.dart';

class MockGetAnalyticsUseCase extends Mock implements GetAnalyticsUseCase {}

void main() {
  late MockGetAnalyticsUseCase getAnalytics;

  setUpAll(() {
    registerFallbackValue(const GetAnalyticsParams());
  });

  setUp(() {
    getAnalytics = MockGetAnalyticsUseCase();
  });

  AnalyticsData data() {
    return AnalyticsData(
      summary: const AnalyticsSummary(
        totalReadingSeconds: 3600,
        totalPagesRead: 12,
        totalVersesRead: 240,
        totalSessionsCount: 3,
        totalKhatamCompleted: 1,
        totalActiveDays: 4,
        currentStreak: 2,
        longestStreak: 5,
      ),
      speedInsight: const AnalyticsSpeedInsight(
        averageMinutesPerPage: 2.5,
        primeTimeWindow: '05:00 - 07:00',
        timeDistribution: TimeDistribution(
          subuh: 30,
          dhuha: 10,
          dzuhur: 20,
          ashar: 15,
          maghrib: 15,
          isya: 5,
          night: 5,
        ),
      ),
      comparison: const AnalyticsComparison(
        thisWeek: PeriodComparisonMetric(
          durationSeconds: 3600,
          pagesRead: 12,
          sessionCount: 3,
        ),
        lastWeek: PeriodComparisonMetric(
          durationSeconds: 1800,
          pagesRead: 6,
          sessionCount: 2,
        ),
        thisMonth: PeriodComparisonMetric(
          durationSeconds: 7200,
          pagesRead: 24,
          sessionCount: 6,
        ),
        lastMonth: PeriodComparisonMetric(
          durationSeconds: 5400,
          pagesRead: 18,
          sessionCount: 5,
        ),
      ),
      weeklyOverview: WeeklyOverview(
        weekRange: '1 - 7 Sep',
        totalDurationSeconds: 3600,
        totalPagesRead: 12,
        dailyTargetMinutes: 15,
        bars: [],
      ),
      monthlyOverview: MonthlyOverview(
        month: 'September',
        year: 2026,
        monthLabel: 'September 2026',
        totalDurationSeconds: 7200,
        totalPagesRead: 24,
        totalVersesRead: 480,
        juzEstimate: 1.2,
        completionPercentage: 40,
        weeksBreakdown: const [],
        calendar: const [],
      ),
      recentSessions: const [],
      completedPlans: const [],
    );
  }

  group('isAnalyticsProRequired', () {
    test('true untuk 422 ANALYTICS_PRO_REQUIRED', () {
      expect(
        isAnalyticsProRequired(
          const ServerFailure(
            message: 'Pro required',
            code: 'ANALYTICS_PRO_REQUIRED',
            statusCode: 422,
          ),
        ),
        isTrue,
      );
    });

    test('false untuk 422 kode lain', () {
      expect(
        isAnalyticsProRequired(
          const ServerFailure(
            message: 'Validation',
            code: 'OTHER_CODE',
            statusCode: 422,
          ),
        ),
        isFalse,
      );
    });

    test('false untuk failure non-server', () {
      expect(
        isAnalyticsProRequired(const NetworkFailure(message: 'Offline')),
        isFalse,
      );
    });
  });

  group('AnalyticsBloc', () {
    blocTest<AnalyticsBloc, AnalyticsState>(
      'emits Failure(proRequired: true) saat server menolak dengan 422',
      build: () {
        when(() => getAnalytics(any())).thenAnswer(
          (_) async => const Left<Failure, AnalyticsData>(
            ServerFailure(
              message: 'Statistik hanya untuk Pro',
              code: 'ANALYTICS_PRO_REQUIRED',
              statusCode: 422,
            ),
          ),
        );
        return AnalyticsBloc(getAnalytics);
      },
      act: (bloc) => bloc.add(const LoadAnalyticsEvent()),
      expect: () => [
        const AnalyticsLoading(),
        const AnalyticsFailure('Statistik hanya untuk Pro', proRequired: true),
      ],
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'emits Failure(proRequired: false) untuk error generik',
      build: () {
        when(() => getAnalytics(any())).thenAnswer(
          (_) async => const Left<Failure, AnalyticsData>(
            ServerFailure(message: 'Server error', statusCode: 500),
          ),
        );
        return AnalyticsBloc(getAnalytics);
      },
      act: (bloc) => bloc.add(const LoadAnalyticsEvent()),
      expect: () => [
        const AnalyticsLoading(),
        const AnalyticsFailure('Server error'),
      ],
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'emits Loaded saat sukses',
      build: () {
        when(() => getAnalytics(any()))
            .thenAnswer((_) async => Right<Failure, AnalyticsData>(data()));
        return AnalyticsBloc(getAnalytics);
      },
      act: (bloc) => bloc.add(const LoadAnalyticsEvent()),
      expect: () => [const AnalyticsLoading(), isA<AnalyticsLoaded>()],
    );
  });
}
