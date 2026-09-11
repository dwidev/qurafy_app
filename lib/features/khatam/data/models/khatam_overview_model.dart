import '../../domain/entities/khatam_overview.dart';

class KhatamOverviewModel extends KhatamOverview {
  const KhatamOverviewModel({
    required super.totalDays,
    required super.completedDays,
    required super.missedDays,
    required super.remainingDays,
    required super.currentDay,
    required super.totalPages,
    required super.readPages,
    required super.progressPercentage,
    required super.status,
    required super.streakDays,
  });

  factory KhatamOverviewModel.fromJson(Map<String, dynamic> json) {
    final progressObj = json['progress'] is Map<String, dynamic>
        ? json['progress'] as Map<String, dynamic>
        : json;

    final totalPages =
        progressObj['totalPages'] as int? ??
        progressObj['total_pages'] as int? ??
        604;
    final readPages =
        progressObj['readPages'] as int? ??
        progressObj['read_pages'] as int? ??
        0;
    final progressPct =
        (progressObj['progressPercentage'] as num? ??
                progressObj['progress_percentage'] as num? ??
                (readPages / (totalPages > 0 ? totalPages : 1) * 100))
            .toDouble();

    return KhatamOverviewModel(
      totalDays: json['totalDays'] as int? ?? json['total_days'] as int? ?? 30,
      completedDays:
          json['completedDays'] as int? ?? json['completed_days'] as int? ?? 0,
      missedDays:
          json['missedDays'] as int? ?? json['missed_days'] as int? ?? 0,
      remainingDays:
          json['remainingDays'] as int? ?? json['remaining_days'] as int? ?? 30,
      currentDay:
          json['currentDay'] as int? ?? json['current_day'] as int? ?? 1,
      totalPages: totalPages,
      readPages: readPages,
      progressPercentage: progressPct,
      status: json['status'] as String? ?? 'active',
      streakDays:
          json['streakDays'] as int? ?? json['streak_days'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalDays': totalDays,
      'completedDays': completedDays,
      'missedDays': missedDays,
      'remainingDays': remainingDays,
      'currentDay': currentDay,
      'totalPages': totalPages,
      'readPages': readPages,
      'progressPercentage': progressPercentage,
      'status': status,
      'streakDays': streakDays,
    };
  }
}
