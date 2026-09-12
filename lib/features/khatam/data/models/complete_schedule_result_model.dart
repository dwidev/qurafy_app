import '../../domain/entities/complete_schedule_result.dart';
import 'khatam_progress_model.dart';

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
      progress: KhatamProgressModel.fromJson(progressObj),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scheduleId': scheduleId,
      'status': status,
      'isPlanCompleted': isPlanCompleted,
      'progress': (progress as KhatamProgressModel).toJson(),
    };
  }
}
