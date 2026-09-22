import 'package:injectable/injectable.dart';

import '../../domain/entities/analytics_data.dart';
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
    int? days,
    int? recentLimit,
  }) async {
    return _remoteDataSource.getAnalytics(
      month: month,
      year: year,
      days: days,
      recentLimit: recentLimit,
    );
  }
}
