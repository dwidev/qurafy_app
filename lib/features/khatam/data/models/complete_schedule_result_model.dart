import '../../domain/entities/complete_schedule_result.dart';

class CompleteScheduleProgressModel extends CompleteScheduleProgress {
  const CompleteScheduleProgressModel({
    required super.dayNumber,
    required super.totalDays,
    required super.percentCompleted,
    required super.daysRemaining,
    required super.streak,
    required super.exactDaysDone,
  });

  factory CompleteScheduleProgressModel.fromJson(Map<String, dynamic> json) {
    return CompleteScheduleProgressModel(
      dayNumber: json['dayNumber'] as int? ?? json['day_number'] as int? ?? 1,
      totalDays: json['totalDays'] as int? ?? json['total_days'] as int? ?? 30,
      percentCompleted:
          (json['percentCompleted'] as num? ??
                  json['percent_completed'] as num? ??
                  0)
              .toDouble(),
      daysRemaining:
          json['daysRemaining'] as int? ??
          json['days_remaining'] as int? ??
          json['remainingDays'] as int? ??
          json['remaining_days'] as int? ??
          0,
      streak:
          json['streak'] as int? ??
          json['streakDays'] as int? ??
          json['streak_days'] as int? ??
          0,
      exactDaysDone:
          json['exactDaysDone'] as int? ?? json['exact_days_done'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dayNumber': dayNumber,
      'totalDays': totalDays,
      'percentCompleted': percentCompleted,
      'daysRemaining': daysRemaining,
      'streak': streak,
      'exactDaysDone': exactDaysDone,
    };
  }
}

class CompleteScheduleResultModel extends CompleteScheduleResult {
  const CompleteScheduleResultModel({
    required super.scheduleId,
    required super.status,
    required super.isPlanCompleted,
    required super.progress,
  });

  factory CompleteScheduleResultModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final progressObj = (data['progress'] is Map<String, dynamic>)
        ? data['progress'] as Map<String, dynamic>
        : data;

    return CompleteScheduleResultModel(
      scheduleId:
          data['scheduleId'] as String? ?? data['schedule_id'] as String? ?? '',
      status: data['status'] as String? ?? 'completed',
      isPlanCompleted:
          data['isPlanCompleted'] as bool? ??
          data['is_plan_completed'] as bool? ??
          false,
      progress: CompleteScheduleProgressModel.fromJson(progressObj),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scheduleId': scheduleId,
      'status': status,
      'isPlanCompleted': isPlanCompleted,
      'progress': (progress as CompleteScheduleProgressModel).toJson(),
    };
  }
}
