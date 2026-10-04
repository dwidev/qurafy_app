import '../entities/analytics_data.dart';
import '../entities/yearly_analytics.dart';

abstract class AnalyticsRepository {
  Future<AnalyticsData> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
  });

  Future<YearlyAnalytics> getYearlyAnalytics(int year);
}
