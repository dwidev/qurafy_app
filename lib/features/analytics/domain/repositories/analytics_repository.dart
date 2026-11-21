import '../entities/analytics_data.dart';
import '../entities/analytics_period.dart';

abstract class AnalyticsRepository {
  /// [forceRefresh] melewati cache in-memory untuk parameter ini.
  Future<AnalyticsData> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
    AnalyticsPeriod? period,
    bool forceRefresh = false,
  });
}
