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
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_event.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_state.dart';

class MockGetAnalyticsUseCase extends Mock implements GetAnalyticsUseCase {}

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

  setUp(() {
    mockUseCase = MockGetAnalyticsUseCase();
    registerFallbackValue(const GetAnalyticsParams());
  });

  group('AnalyticsBloc cache', () {
    blocTest<AnalyticsBloc, AnalyticsState>(
      'params sama dipanggil dua kali → usecase hanya dipanggil satu kali',
      build: () {
        when(() => mockUseCase(any()))
            .thenAnswer((_) async => Right(_makeData()));
        return AnalyticsBloc(mockUseCase);
      },
      act: (bloc) async {
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockUseCase(any())).called(1);
      },
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'params berbeda → usecase dipanggil masing-masing',
      build: () {
        var callCount = 0;
        when(() => mockUseCase(any())).thenAnswer((_) async {
          callCount++;
          return Right(_makeData(pages: callCount * 10));
        });
        return AnalyticsBloc(mockUseCase);
      },
      act: (bloc) async {
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 1, period: AnalyticsPeriod.week),
        );
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<AnalyticsLoading>(),
        isA<AnalyticsLoaded>(),
        isA<AnalyticsLoaded>(),
      ],
      verify: (_) {
        verify(() => mockUseCase(any())).called(2);
      },
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'kembali ke params pertama setelah berpindah → dari cache',
      build: () {
        var callCount = 0;
        when(() => mockUseCase(any())).thenAnswer((_) async {
          callCount++;
          return Right(_makeData(pages: callCount * 10));
        });
        return AnalyticsBloc(mockUseCase);
      },
      act: (bloc) async {
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 1, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockUseCase(any())).called(2);
      },
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'RefreshAnalyticsEvent menghapus cache dan memanggil ulang API',
      build: () {
        when(() => mockUseCase(any()))
            .thenAnswer((_) async => Right(_makeData()));
        return AnalyticsBloc(mockUseCase);
      },
      act: (bloc) async {
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const RefreshAnalyticsEvent(
            weekOffset: 0,
            period: AnalyticsPeriod.week,
          ),
        );
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockUseCase(any())).called(2);
      },
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'setelah refresh, Load dengan params berbeda juga memanggil API '
      '(cache sudah dihapus semua)',
      build: () {
        when(() => mockUseCase(any()))
            .thenAnswer((_) async => Right(_makeData()));
        return AnalyticsBloc(mockUseCase);
      },
      act: (bloc) async {
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(
            month: 11,
            year: 2026,
            period: AnalyticsPeriod.month,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const RefreshAnalyticsEvent(
            weekOffset: 0,
            period: AnalyticsPeriod.week,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(
            month: 11,
            year: 2026,
            period: AnalyticsPeriod.month,
          ),
        );
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockUseCase(any())).called(4);
      },
    );

    blocTest<AnalyticsBloc, AnalyticsState>(
      'API gagal → tidak masuk cache, coba lagi tetap hit API',
      build: () {
        var callCount = 0;
        when(() => mockUseCase(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) {
            return const Left(ServerFailure(message: 'oops'));
          }
          return Right(_makeData());
        });
        return AnalyticsBloc(mockUseCase);
      },
      act: (bloc) async {
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const LoadAnalyticsEvent(weekOffset: 0, period: AnalyticsPeriod.week),
        );
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<AnalyticsLoading>(),
        isA<AnalyticsFailure>(),
        isA<AnalyticsLoading>(),
        isA<AnalyticsLoaded>(),
      ],
      verify: (_) {
        verify(() => mockUseCase(any())).called(2);
      },
    );
  });
}
