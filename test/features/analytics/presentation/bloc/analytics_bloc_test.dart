import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_data.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_duration.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_period.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_speed_insight.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_summary.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/get_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/refresh_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_event.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_state.dart';

class MockGetAnalyticsUseCase extends Mock implements GetAnalyticsUseCase {}

class MockRefreshAnalyticsUseCase extends Mock
    implements RefreshAnalyticsUseCase {}

AnalyticsData _makeData({int pages = 5, String type = 'weekly'}) =>
    AnalyticsData(
      summary: AnalyticsSummary(
        totalReading: const AnalyticsDuration(
          seconds: 600,
          minutes: 10,
          hours: 0,
        ),
        totalPagesRead: pages,
        totalVersesRead: 20,
        totalSessionsCount: 2,
        totalKhatamCompleted: 0,
        totalActiveDays: 3,
        currentStreak: 1,
        longestStreak: 3,
      ),
      speedInsight: const AnalyticsSpeedInsight(
        averageMinutesPerPage: 2.0,
        primeTimeWindow: '05:00 – 06:00',
        timeDistribution: TimeDistribution(
          subuh: 10,
          dhuha: 0,
          dzuhur: 0,
          ashar: 0,
          maghrib: 0,
          isya: 0,
          night: 0,
        ),
      ),
      overviewType: type,
    );

void main() {
  late MockGetAnalyticsUseCase mockUseCase;
  late MockRefreshAnalyticsUseCase mockRefreshUseCase;

  setUp(() {
    mockUseCase = MockGetAnalyticsUseCase();
    mockRefreshUseCase = MockRefreshAnalyticsUseCase();
    registerFallbackValue(const GetAnalyticsParams());
  });

  AnalyticsBloc buildBloc() => AnalyticsBloc(mockUseCase, mockRefreshUseCase);

  group('AnalyticsBloc', () {
    blocTest<AnalyticsBloc, AnalyticsState>(
      'memuat data lewat usecase biasa',
      build: () {
        when(() => mockUseCase(any()))
            .thenAnswer((_) async => Right(_makeData()));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const LoadAnalyticsEvent(weekOffset: 0)),
      expect: () => [
        const AnalyticsLoading(),
        isA<AnalyticsLoaded>().having(
          (s) => s.data.summary.totalPagesRead,
          'totalPagesRead',
          5,
        ),
      ],
      verify: (_) => verify(() => mockUseCase(any())).called(1),
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'refresh memakai usecase yang melewati cache',
      build: () {
        when(() => mockUseCase(any()))
            .thenAnswer((_) async => Right(_makeData()));
        when(() => mockRefreshUseCase(any()))
            .thenAnswer((_) async => Right(_makeData(pages: 9)));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const LoadAnalyticsEvent(weekOffset: 0));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const RefreshAnalyticsEvent(weekOffset: 0));
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const AnalyticsLoading(),
        isA<AnalyticsLoaded>(),
        isA<AnalyticsLoaded>()
            .having((s) => s.isRefreshing, 'isRefreshing', true)
            .having((s) => s.data.summary.totalPagesRead, 'halaman', 5),
        isA<AnalyticsLoaded>()
            .having((s) => s.isRefreshing, 'isRefreshing', false)
            .having((s) => s.data.summary.totalPagesRead, 'halaman', 9),
      ],
      verify: (_) {
        verify(() => mockUseCase(any())).called(1);
        verify(() => mockRefreshUseCase(any())).called(1);
      },
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'gagal memuat saat belum ada data → state failure',
      build: () {
        when(
          () => mockUseCase(any()),
        ).thenAnswer((_) async => const Left(ServerFailure(message: 'oops')));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const LoadAnalyticsEvent(weekOffset: 0)),
      expect: () => [const AnalyticsLoading(), const AnalyticsFailure('oops')],
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'gagal memuat saat data sudah tampil → data lama dipertahankan',
      build: () {
        var calls = 0;
        when(() => mockUseCase(any())).thenAnswer((_) async {
          calls++;
          if (calls == 1) return Right(_makeData());
          return const Left(ServerFailure(message: 'oops'));
        });
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const LoadAnalyticsEvent(weekOffset: 0));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 1, period: AnalyticsPeriod.week),
        );
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [const AnalyticsLoading(), isA<AnalyticsLoaded>()],
    );
  });
}
