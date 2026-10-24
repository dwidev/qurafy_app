import 'package:injectable/injectable.dart';

import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_period.dart';
import '../../domain/entities/yearly_analytics.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../datasources/analytics_remote_data_source.dart';

@LazySingleton(as: AnalyticsRepository)
class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final AnalyticsRemoteDataSource _remoteDataSource;

  AnalyticsRepositoryImpl(this._remoteDataSource);

  @override
  Future<AnalyticsData> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
    AnalyticsPeriod? period,
  }) async {
    return _remoteDataSource.getAnalytics(
      month: month,
      year: year,
      weekOffset: weekOffset,
      days: days,
      recentLimit: recentLimit,
      period: period,
    );
  }

  @override
  Future<YearlyAnalytics> getYearlyAnalytics(int year) async {
    return _remoteDataSource.getYearlyAnalytics(year);
  }
}
