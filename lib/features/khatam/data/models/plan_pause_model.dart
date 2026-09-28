import '../../domain/entities/plan_pause.dart';

class PlanPauseModel extends PlanPause {
  const PlanPauseModel({
    required super.sequence,
    required super.startDate,
    required super.endDate,
    super.shiftDays = 0,
    super.reasonCode,
    super.reasonNote,
  });

  factory PlanPauseModel.fromJson(Map<String, dynamic> json) {
    final start = DateTime.tryParse(json['startDate'] as String? ?? '');
    final end = DateTime.tryParse(json['endDate'] as String? ?? '');

    // Tanggal rusak tidak boleh menjatuhkan seluruh payload: satu baris jeda
    // dibiarkan memakai tanggal lain daripada kehilangan plan dan jadwalnya.
    final fallback = DateTime.now();

    return PlanPauseModel(
      sequence: json['sequence'] as int? ?? 0,
      startDate: start ?? fallback,
      endDate: end ?? start ?? fallback,
      shiftDays: json['shiftDays'] as int? ?? 0,
      reasonCode: json['reasonCode'] as String?,
      reasonNote: json['reasonNote'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sequence': sequence,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'shiftDays': shiftDays,
      if (reasonCode != null) 'reasonCode': reasonCode,
      if (reasonNote != null) 'reasonNote': reasonNote,
    };
  }
}
