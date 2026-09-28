import '../../domain/entities/pause_result.dart';
import 'khatam_plan_model.dart';

class PauseResultModel extends PauseResult {
  const PauseResultModel({
    required super.plan,
    required super.projectedTargetDate,
    required super.projectedShiftDays,
  });

  factory PauseResultModel.fromJson(Map<String, dynamic> json) {
    final plan = KhatamPlanModel.fromJson(json['plan'] as Map<String, dynamic>);
    final projection = json['projection'] as Map<String, dynamic>? ?? const {};

    return PauseResultModel(
      plan: plan,
      // Proyeksi hilang bukan alasan menolak seluruh response: target plan yang
      // berlaku tetap dipakai sebagai jatuhan.
      projectedTargetDate:
          DateTime.tryParse(
            projection['projectedTargetDate'] as String? ?? '',
          ) ??
          plan.targetDate,
      projectedShiftDays: projection['shiftDays'] as int? ?? 0,
    );
  }
}
