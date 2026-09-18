import 'package:equatable/equatable.dart';

import 'analytics_comparison.dart';
import 'analytics_speed_insight.dart';
import 'analytics_summary.dart';
import 'completed_plan_item.dart';
import 'daily_stat_item.dart';
import 'recent_session_item.dart';

class AnalyticsData extends Equatable {
  final AnalyticsSummary summary;
  final AnalyticsSpeedInsight speedInsight;
  final AnalyticsComparison comparison;
  final List<DailyStatItem> dailyStats;
  final List<RecentSessionItem> recentSessions;
  final List<CompletedPlanItem> completedPlans;

  const AnalyticsData({
    required this.summary,
    required this.speedInsight,
    required this.comparison,
    required this.dailyStats,
    required this.recentSessions,
    required this.completedPlans,
  });

  @override
  List<Object?> get props => [
    summary,
    speedInsight,
    comparison,
    dailyStats,
    recentSessions,
    completedPlans,
  ];
}
