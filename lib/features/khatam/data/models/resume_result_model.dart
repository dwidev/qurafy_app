import '../../domain/entities/resume_result.dart';
import 'khatam_plan_model.dart';
import 'khatam_schedule_model.dart';
import 'reading_position_model.dart';

class ResumeResultModel extends ResumeResult {
  const ResumeResultModel({
    required super.plan,
    required super.oldTargetDate,
    required super.newTargetDate,
    required super.shiftDays,
    super.resumedFrom,
    super.schedules = const [],
  });

  factory ResumeResultModel.fromJson(Map<String, dynamic> json) {
    final plan = KhatamPlanModel.fromJson(json['plan'] as Map<String, dynamic>);
    final shift = json['shift'] as Map<String, dynamic>? ?? const {};

    final oldTargetDate =
        DateTime.tryParse(shift['oldTargetDate'] as String? ?? '') ??
        plan.targetDate;
    final newTargetDate =
        DateTime.tryParse(shift['newTargetDate'] as String? ?? '') ??
        plan.targetDate;

    final resumedFromRaw = shift['resumedFrom'];

    final schedulesRaw = json['schedules'] as List<dynamic>? ?? const [];

    return ResumeResultModel(
      plan: plan,
      oldTargetDate: oldTargetDate,
      newTargetDate: newTargetDate,
      shiftDays: shift['shiftDays'] as int? ?? 0,
      resumedFrom: resumedFromRaw is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(resumedFromRaw)
          : null,
      schedules: schedulesRaw
          .whereType<Map<String, dynamic>>()
          .map(KhatamScheduleModel.fromJson)
          .toList(),
    );
  }
}
