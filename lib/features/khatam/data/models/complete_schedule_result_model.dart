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
      dayNumber: json['dayNumber'] as int? ?? 1,
      totalDays: json['totalDays'] as int? ?? 30,
      percentCompleted: (json['percentCompleted'] as num? ?? 0).toDouble(),
      daysRemaining: json['daysRemaining'] as int? ?? 0,
      streak: json['streak'] as int? ?? 0,
      exactDaysDone: json['exactDaysDone'] as int? ?? 0,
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
    final progressObj = json['progress'] as Map<String, dynamic>? ?? {};

    return CompleteScheduleResultModel(
      scheduleId: json['scheduleId'] as String? ?? '',
      status: json['status'] as String? ?? 'completed',
      isPlanCompleted: json['isPlanCompleted'] as bool? ?? false,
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
