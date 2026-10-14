import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';
import 'khatam_plan.dart';
import 'khatam_schedule.dart';

/// Hasil `POST /plans/:id/resume` (`docs/api-contract.md` §3.14).
///
/// Angka di sini yang wajib ditampilkan ke pengguna, bukan hitungan klien:
/// melanjut lebih awal memotong jeda, sehingga [shiftDays] bisa lebih kecil
/// daripada proyeksi yang ditampilkan saat jeda dinyatakan.
class ResumeResult extends Equatable {
  final KhatamPlan plan;
  final DateTime oldTargetDate;
  final DateTime newTargetDate;
  final int shiftDays;
  final Position? resumedFrom;

  /// Jadwal baru dari tanggal resume sampai target baru.
  final List<KhatamSchedule> schedules;

  const ResumeResult({
    required this.plan,
    required this.oldTargetDate,
    required this.newTargetDate,
    required this.shiftDays,
    this.resumedFrom,
    this.schedules = const [],
  });

  @override
  List<Object?> get props => [
    plan,
    oldTargetDate,
    newTargetDate,
    shiftDays,
    resumedFrom,
    schedules,
  ];
}
