import '../entities/analytics_data.dart';

abstract class AnalyticsRepository {
  Future<AnalyticsData> getAnalytics({
    int? month,
    int? year,
    int? days,
    int? recentLimit,
  });
}
