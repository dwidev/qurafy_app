import '../../domain/entities/analytics_summary.dart';
import 'analytics_duration_model.dart';

class AnalyticsSummaryModel extends AnalyticsSummary {
  const AnalyticsSummaryModel({
    required super.totalReading,
    required super.totalPagesRead,
    required super.totalVersesRead,
    required super.totalSessionsCount,
    required super.totalKhatamCompleted,
    required super.totalActiveDays,
    required super.currentStreak,
    required super.longestStreak,
    super.lastActiveDate,
  });

  factory AnalyticsSummaryModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummaryModel(
      totalReading: AnalyticsDurationModel.fromJson(json['totalReading']),
      totalPagesRead: json['totalPagesRead'] as int? ?? 0,
      totalVersesRead: json['totalVersesRead'] as int? ?? 0,
      totalSessionsCount: json['totalSessionsCount'] as int? ?? 0,
      totalKhatamCompleted: json['totalKhatamCompleted'] as int? ?? 0,
      totalActiveDays: json['totalActiveDays'] as int? ?? 0,
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      lastActiveDate: json['lastActiveDate'] != null
          ? DateTime.tryParse(json['lastActiveDate'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalReading': (totalReading as AnalyticsDurationModel).toJson(),
      'totalPagesRead': totalPagesRead,
      'totalVersesRead': totalVersesRead,
      'totalSessionsCount': totalSessionsCount,
      'totalKhatamCompleted': totalKhatamCompleted,
      'totalActiveDays': totalActiveDays,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastActiveDate': lastActiveDate?.toIso8601String().split('T').first,
    };
  }
}
