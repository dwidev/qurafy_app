import 'package:equatable/equatable.dart';

import 'khatam_plan.dart';

/// Hasil `POST /plans/:id/pause` (`docs/api-contract.md` §3.13).
///
/// [projectedTargetDate] adalah proyeksi, bukan target final: pergeseran nyata
/// baru terjadi saat resume, dan bisa lebih pendek bila pengguna melanjut lebih
/// awal.
class PauseResult extends Equatable {
  final KhatamPlan plan;
  final DateTime projectedTargetDate;
  final int projectedShiftDays;

  const PauseResult({
    required this.plan,
    required this.projectedTargetDate,
    required this.projectedShiftDays,
  });

  @override
  List<Object?> get props => [plan, projectedTargetDate, projectedShiftDays];
}
