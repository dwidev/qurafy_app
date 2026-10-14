import 'package:equatable/equatable.dart';

import 'pause_reason.dart';

/// Satu baris jeda pada sebuah KhatamPlan (`docs/api-contract.md` §3.13).
///
/// Jeda bukan status rencana: rencana tetap `active`, dan [shiftDays] baru
/// terisi setelah jeda berakhir — selama jeda berjalan nilainya masih 0.
class PlanPause extends Equatable {
  final int sequence;
  final DateTime startDate;
  final DateTime endDate;
  final int shiftDays;

  /// Alasan yang dikirim pengguna. Keduanya opsional, dan [reasonNote] hanya
  /// sah bila [reasonCode] terisi.
  final String? reasonCode;
  final String? reasonNote;

  const PlanPause({
    required this.sequence,
    required this.startDate,
    required this.endDate,
    this.shiftDays = 0,
    this.reasonCode,
    this.reasonNote,
  });

  PauseReason? get reason => PauseReason.fromCode(reasonCode);

  /// Teks yang ditampilkan untuk alasan: catatan pengguna bila ada, kalau tidak
  /// label pilihannya. `null` bila jeda tanpa alasan.
  String? get reasonDisplay {
    final note = reasonNote?.trim();
    if (note != null && note.isNotEmpty) return note;

    return reason?.label;
  }

  /// Rentang jeda inklusif; dipakai untuk menandai hari di kalender dan daftar
  /// perjalanan.
  bool covers(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  /// Jeda yang masih berjalan belum punya [shiftDays], jadi panjangnya dihitung
  /// dari rentangnya sendiri.
  int get effectiveShiftDays {
    if (shiftDays > 0) return shiftDays;
    final days = DateTime(endDate.year, endDate.month, endDate.day)
        .difference(DateTime(startDate.year, startDate.month, startDate.day))
        .inDays;
    return days < 0 ? 0 : days + 1;
  }

  @override
  List<Object?> get props => [
    sequence,
    startDate,
    endDate,
    shiftDays,
    reasonCode,
    reasonNote,
  ];
}
