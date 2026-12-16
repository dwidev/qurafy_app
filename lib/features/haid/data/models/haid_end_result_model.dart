import '../../domain/entities/haid_pause.dart';
import 'haid_period_model.dart';

class HaidEndResultModel extends HaidEndResult {
  const HaidEndResultModel({required super.period, super.planTargetDate});

  factory HaidEndResultModel.fromJson(Map<String, dynamic> json) {
    final periodRaw = json['period'];
    if (periodRaw is! Map<String, dynamic>) {
      throw const FormatException('Respons selesai haid tidak memuat periode.');
    }
    final planRaw = json['plan'];
    DateTime? targetDate;
    if (planRaw is Map<String, dynamic>) {
      final parsed = DateTime.tryParse(planRaw['targetDate'] as String? ?? '');
      targetDate = parsed == null
          ? null
          : DateTime(parsed.year, parsed.month, parsed.day);
    }
    return HaidEndResultModel(
      period: HaidPeriodModel.fromJson(periodRaw),
      planTargetDate: targetDate,
    );
  }
}
