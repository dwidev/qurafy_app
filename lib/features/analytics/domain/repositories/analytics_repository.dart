import '../entities/analytics_data.dart';
import '../entities/analytics_period.dart';

abstract class AnalyticsRepository {
  Future<AnalyticsData> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
    AnalyticsPeriod? period,
  });
}
