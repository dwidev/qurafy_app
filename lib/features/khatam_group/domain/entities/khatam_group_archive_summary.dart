import 'package:equatable/equatable.dart';

import 'khatam_group.dart';

/// Status satu grup di daftar riwayat (`docs/api-contract.md` §3.20.0).
///
/// Status **bukan penilaian** — tak ada urutan "rajin/malas" (`BR-GROUP-3`).
enum KhatamGroupArchiveStatus {
  active('Aktif'),
  completed('Tuntas'),
  left('Keluar'),
  archived('Diarsipkan');

  const KhatamGroupArchiveStatus(this.label);

  /// Label UI status riwayat.
  final String label;

  String get wireValue => name;

  /// Memetakan nilai `status` wire ke enum. Nilai tak dikenal jatuh ke
  /// [KhatamGroupArchiveStatus.active].
  static KhatamGroupArchiveStatus fromWire(String? value) {
    switch (value) {
      case 'completed':
        return KhatamGroupArchiveStatus.completed;
      case 'left':
        return KhatamGroupArchiveStatus.left;
      case 'archived':
        return KhatamGroupArchiveStatus.archived;
      case 'active':
      default:
        return KhatamGroupArchiveStatus.active;
    }
  }
}

/// Ringkasan satu grup pada daftar riwayat (`docs/api-contract.md` §3.20.0).
class KhatamGroupArchiveSummary extends Equatable {
  final KhatamGroup group;
  final KhatamGroupArchiveStatus status;

  /// Porsi tuntas saat grup berakhir.
  final int portionsDone;

  /// Total porsi grup. Klien menandai "tuntas penuh" bila
  /// `portionsDone >= portionsTotal`.
  final int portionsTotal;

  /// Jumlah anggota yang pernah ikut.
  final int memberCount;

  const KhatamGroupArchiveSummary({
    required this.group,
    required this.status,
    required this.portionsDone,
    required this.portionsTotal,
    required this.memberCount,
  });

  /// Apakah seluruh porsi grup sudah tuntas.
  bool get isComplete => portionsTotal > 0 && portionsDone >= portionsTotal;

  /// Label status untuk UI. Grup `completed` yang porsinya belum penuh tampil
  /// sebagai "Berakhir", bukan "Tuntas" (D6).
  String get statusLabel =>
      status == KhatamGroupArchiveStatus.completed && !isComplete
      ? 'Berakhir'
      : status.label;

  @override
  List<Object?> get props => [
    group,
    status,
    portionsDone,
    portionsTotal,
    memberCount,
  ];
}
