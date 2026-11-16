import '../../domain/entities/complete_schedule_result.dart';
import '../../../milestone/data/models/milestone_overlay_model.dart';
import 'khatam_progress_model.dart';
import 'schedule_reflection_model.dart';

class CompleteScheduleResultModel extends CompleteScheduleResult {
  const CompleteScheduleResultModel({
    required super.scheduleId,
    required super.status,
    required super.isPlanCompleted,
    required super.progress,
    super.reflection,
    super.milestone,
  });

  factory CompleteScheduleResultModel.fromJson(Map<String, dynamic> json) {
    final progressObj = json['progress'] as Map<String, dynamic>? ?? {};
    final reflectionObj = json['reflection'] as Map<String, dynamic>?;

    return CompleteScheduleResultModel(
      scheduleId: json['scheduleId'] as String? ?? '',
      status: json['status'] as String? ?? 'completed',
      isPlanCompleted: json['isPlanCompleted'] as bool? ?? false,
      progress: KhatamProgressModel.fromJson(progressObj),
      reflection: reflectionObj != null
          ? ScheduleReflectionModel.fromJson(reflectionObj).toDomain()
          : null,
      milestone: MilestoneOverlayModel.tryFromJson(json['milestone']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scheduleId': scheduleId,
      'status': status,
      'isPlanCompleted': isPlanCompleted,
      'progress': (progress as KhatamProgressModel).toJson(),
      if (reflection != null)
        'reflection': (reflection is ScheduleReflectionModel)
            ? (reflection as ScheduleReflectionModel).toJson()
            : ScheduleReflectionModel(
                id: reflection!.id,
                scheduleId: reflection!.scheduleId,
                feelingEmoji: reflection!.feelingEmoji,
                feelingLabel: reflection!.feelingLabel,
                encryptedContent: reflection!.encryptedContent,
                encryptionIv: reflection!.encryptionIv,
                createdAt: reflection!.createdAt?.toIso8601String(),
              ).toJson(),
    };
  }
}
