import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_period.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../datasources/analytics_remote_data_source.dart';

@LazySingleton(as: AnalyticsRepository)
class AnalyticsRepositoryImpl implements AnalyticsRepository {
  /// Statistik berubah saat ada bacaan baru, jadi cache hanya menutup
  /// perpindahan tab/pekan yang bolak-balik.
  static const Duration _ttl = Duration(minutes: 5);

  final AnalyticsRemoteDataSource _remoteDataSource;
  final QurafyInMemoryCacheManager _cache;

  AnalyticsRepositoryImpl(this._remoteDataSource, this._cache);

  @override
  Future<AnalyticsData> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
    AnalyticsPeriod? period,
    bool forceRefresh = false,
  }) {
    final key =
        'analytics:${period?.name ?? ''}:$month:$year:$weekOffset:$days:$recentLimit';

    return _cache.getOrLoad(
      key,
      () => _remoteDataSource.getAnalytics(
        month: month,
        year: year,
        weekOffset: weekOffset,
        days: days,
        recentLimit: recentLimit,
        period: period,
      ),
      ttl: _ttl,
      ignoreCache: forceRefresh,
    );
  }
}
