import '../../domain/entities/analytics_data.dart';
import 'analytics_comparison_model.dart';
import 'analytics_speed_insight_model.dart';
import 'analytics_summary_model.dart';
import 'completed_plan_model.dart';
import 'recent_session_model.dart';
import 'monthly_overview_model.dart';
import 'weekly_overview_model.dart';

class AnalyticsResponseModel extends AnalyticsData {
  const AnalyticsResponseModel({
    required super.summary,
    required super.speedInsight,
    required super.comparison,
    required super.weeklyOverview,
    required super.monthlyOverview,
    required super.recentSessions,
    required super.completedPlans,
  });

  factory AnalyticsResponseModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsResponseModel(
      summary: AnalyticsSummaryModel.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
      speedInsight: AnalyticsSpeedInsightModel.fromJson(
        json['speedInsight'] as Map<String, dynamic>? ?? {},
      ),
      comparison: AnalyticsComparisonModel.fromJson(
        json['comparison'] as Map<String, dynamic>? ?? {},
      ),
      weeklyOverview: WeeklyOverviewModel.fromJson(
        json['weeklyOverview'] as Map<String, dynamic>? ?? {},
      ),
      monthlyOverview: MonthlyOverviewModel.fromJson(
        json['monthlyOverview'] as Map<String, dynamic>? ?? {},
      ),
      recentSessions: (json['recentSessions'] as List<dynamic>? ?? [])
          .map(
            (item) => RecentSessionModel.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      completedPlans: (json['completedPlans'] as List<dynamic>? ?? [])
          .map(
            (item) => CompletedPlanModel.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'summary': (summary as AnalyticsSummaryModel).toJson(),
      'speedInsight': (speedInsight as AnalyticsSpeedInsightModel).toJson(),
      'comparison': (comparison as AnalyticsComparisonModel).toJson(),
      'weeklyOverview': (weeklyOverview as WeeklyOverviewModel).toJson(),
      'monthlyOverview': (monthlyOverview as MonthlyOverviewModel).toJson(),
      'recentSessions': recentSessions
          .map((item) => (item as RecentSessionModel).toJson())
          .toList(),
      'completedPlans': completedPlans
          .map((item) => (item as CompletedPlanModel).toJson())
          .toList(),
    };
  }
}
