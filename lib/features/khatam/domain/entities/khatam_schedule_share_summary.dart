import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';

/// Ringkasan satu jadwal/porsi untuk kartu bagikan.
///
/// Sumbernya dua endpoint yang bentuknya berbeda — jadwal personal (§3.19) dan
/// porsi Khatam Bareng (§3.20.23) — tetapi kartu bagikan hanya butuh bagian yang
/// sama: rentang bacaan, posisi, dan menit baca. Menyatukannya di sini membuat
/// halaman kartu tidak perlu tahu asal datanya.
class KhatamScheduleShareSummary extends Equatable {
  /// Nama sumber bacaan: nama plan pada jadwal personal (`planName`, §3.19)
  /// atau nama grup pada porsi relay (`groupName`, §3.20.23).
  final String sourceName;

  final int dayNumber;
  final Position startPosition;
  final Position endPosition;

  /// Posisi terakhir yang benar-benar dibaca. Dipakai kartu saat jadwal belum
  /// tuntas — `endPosition` baru bermakna setelah statusnya `completed`/`done`.
  final Position? lastReadPosition;

  /// Total menit baca yang sudah dihitung server; `null` bila belum ada sesi.
  final int? totalDurationMinutes;

  /// Jadwal/porsi sudah tuntas. Hanya saat inilah `endPosition` boleh dipakai
  /// sebagai ujung bacaan di kartu.
  final bool isCompleted;

  const KhatamScheduleShareSummary({
    required this.dayNumber,
    required this.startPosition,
    required this.endPosition,
    required this.sourceName,
    this.lastReadPosition,
    this.totalDurationMinutes,
    this.isCompleted = false,
  });

  /// Ujung bacaan yang jujur untuk kartu: target akhir hanya dipakai bila
  /// jadwal benar-benar tuntas; selain itu pakai posisi terakhir yang dibaca.
  Position get shareEndPosition =>
      isCompleted ? endPosition : (lastReadPosition ?? endPosition);

  @override
  List<Object?> get props => [
    sourceName,
    dayNumber,
    startPosition,
    endPosition,
    lastReadPosition,
    totalDurationMinutes,
    isCompleted,
  ];
}
