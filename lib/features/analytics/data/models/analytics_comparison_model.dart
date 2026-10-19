import '../../domain/entities/analytics_comparison.dart';
import '../../domain/entities/analytics_duration.dart';
import 'analytics_duration_model.dart';

class PeriodComparisonMetricModel extends PeriodComparisonMetric {
  const PeriodComparisonMetricModel({
    required super.duration,
    required super.pagesRead,
    required super.sessionCount,
  });

  factory PeriodComparisonMetricModel.fromJson(Map<String, dynamic> json) {
    return PeriodComparisonMetricModel(
      duration: AnalyticsDurationModel.fromJson(json['duration']),
      pagesRead: json['pagesRead'] as int? ?? 0,
      sessionCount: json['sessionCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'duration': (duration as AnalyticsDurationModel).toJson(),
      'pagesRead': pagesRead,
      'sessionCount': sessionCount,
    };
  }
}

class AnalyticsComparisonModel extends AnalyticsComparison {
  const AnalyticsComparisonModel({
    required super.thisWeek,
    required super.lastWeek,
    required super.thisMonth,
    required super.lastMonth,
  });

  factory AnalyticsComparisonModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsComparisonModel(
      thisWeek: json['thisWeek'] != null
          ? PeriodComparisonMetricModel.fromJson(
              json['thisWeek'] as Map<String, dynamic>,
            )
          : const PeriodComparisonMetricModel(
              duration: AnalyticsDuration.zero,
              pagesRead: 0,
              sessionCount: 0,
            ),
      lastWeek: json['lastWeek'] != null
          ? PeriodComparisonMetricModel.fromJson(
              json['lastWeek'] as Map<String, dynamic>,
            )
          : const PeriodComparisonMetricModel(
              duration: AnalyticsDuration.zero,
              pagesRead: 0,
              sessionCount: 0,
            ),
      thisMonth: json['thisMonth'] != null
          ? PeriodComparisonMetricModel.fromJson(
              json['thisMonth'] as Map<String, dynamic>,
            )
          : const PeriodComparisonMetricModel(
              duration: AnalyticsDuration.zero,
              pagesRead: 0,
              sessionCount: 0,
            ),
      lastMonth: json['lastMonth'] != null
          ? PeriodComparisonMetricModel.fromJson(
              json['lastMonth'] as Map<String, dynamic>,
            )
          : const PeriodComparisonMetricModel(
              duration: AnalyticsDuration.zero,
              pagesRead: 0,
              sessionCount: 0,
            ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'thisWeek': (thisWeek as PeriodComparisonMetricModel).toJson(),
      'lastWeek': (lastWeek as PeriodComparisonMetricModel).toJson(),
      'thisMonth': (thisMonth as PeriodComparisonMetricModel).toJson(),
      'lastMonth': (lastMonth as PeriodComparisonMetricModel).toJson(),
    };
  }
}
