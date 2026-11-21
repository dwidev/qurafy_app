import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/analytics/data/datasources/analytics_remote_data_source.dart';
import 'package:qurafy_app/features/analytics/data/models/analytics_response_model.dart';
import 'package:qurafy_app/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_duration.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_period.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_speed_insight.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_summary.dart';

class MockAnalyticsRemoteDataSource extends Mock
    implements AnalyticsRemoteDataSource {}

void main() {
  late MockAnalyticsRemoteDataSource remote;
  late AnalyticsRepositoryImpl repository;

  AnalyticsResponseModel data() => AnalyticsResponseModel(
    summary: AnalyticsSummary(
      totalReading: const AnalyticsDuration(seconds: 60, minutes: 1, hours: 0),
      totalPagesRead: 1,
      totalVersesRead: 2,
      totalSessionsCount: 1,
      totalKhatamCompleted: 0,
      totalActiveDays: 1,
      currentStreak: 1,
      longestStreak: 1,
    ),
    speedInsight: const AnalyticsSpeedInsight(
      averageMinutesPerPage: 1.0,
      primeTimeWindow: '05:00 – 06:00',
      timeDistribution: TimeDistribution(
        subuh: 1,
        dhuha: 0,
        dzuhur: 0,
        ashar: 0,
        maghrib: 0,
        isya: 0,
        night: 0,
      ),
    ),
    overviewType: 'weekly',
  );

  setUp(() {
    remote = MockAnalyticsRemoteDataSource();
    repository = AnalyticsRepositoryImpl(remote, QurafyInMemoryCacheManager());
    when(
      () => remote.getAnalytics(
        month: any(named: 'month'),
        year: any(named: 'year'),
        weekOffset: any(named: 'weekOffset'),
        days: any(named: 'days'),
        recentLimit: any(named: 'recentLimit'),
        period: any(named: 'period'),
      ),
    ).thenAnswer((_) async => data());
  });

  test('parameter sama dipanggil dua kali hanya hit remote sekali', () async {
    await repository.getAnalytics(weekOffset: 0);
    await repository.getAnalytics(weekOffset: 0);

    verify(
      () => remote.getAnalytics(
        month: null,
        year: null,
        weekOffset: 0,
        days: null,
        recentLimit: null,
        period: null,
      ),
    ).called(1);
  });

  test('parameter berbeda memakai entry cache berbeda', () async {
    await repository.getAnalytics(weekOffset: 0);
    await repository.getAnalytics(weekOffset: 1, period: AnalyticsPeriod.week);

    verify(
      () => remote.getAnalytics(
        month: null,
        year: null,
        weekOffset: 0,
        days: null,
        recentLimit: null,
        period: null,
      ),
    ).called(1);
    verify(
      () => remote.getAnalytics(
        month: null,
        year: null,
        weekOffset: 1,
        days: null,
        recentLimit: null,
        period: AnalyticsPeriod.week,
      ),
    ).called(1);
  });

  test('forceRefresh melewati cache untuk parameter yang sama', () async {
    await repository.getAnalytics(weekOffset: 0);
    await repository.getAnalytics(weekOffset: 0, forceRefresh: true);

    verify(
      () => remote.getAnalytics(
        month: null,
        year: null,
        weekOffset: 0,
        days: null,
        recentLimit: null,
        period: null,
      ),
    ).called(2);
  });
}
