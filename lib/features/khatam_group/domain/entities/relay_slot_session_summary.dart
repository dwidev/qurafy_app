import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
import '../../../quran/domain/entities/position.dart';

/// Ringkasan sesi baca **satu porsi** relay (`sessionSummary` pada `RelaySlot`,
/// `docs/api-contract.md` §3.20.3) — bukan ringkasan orang.
///
/// Bentuknya sengaja meniru `sessionSummary` khatam personal (§3.3/§3.5/§3.11)
/// supaya kartu jadwal grup dan kartu jadwal personal bisa merender informasi
/// yang sama ("2 sesi · 13 mnt · terakhir hal. 3"), hanya dengan sumber data
/// yang berbeda.
///
/// Dua posisi di dalamnya **berbeda maksud** dan tidak boleh disamakan:
/// - [lastReadPosition] = posisi yang terakhir **disentuh** (akhir sesi
///   terakhir).
/// - [resumePosition] = posisi **lanjut baca** (ujung terjauh + 1). `null` bila
///   porsi bukan milik pemanggil, porsi sudah `done`, belum ada sesi berakhir,
///   atau bacaan sudah sampai ayat terakhir Al-Qur'an.
class RelaySlotSessionSummary extends Equatable {
  /// Jumlah sesi pada porsi ini.
  final int sessionCount;

  /// Jumlah durasi seluruh sesi porsi. Memakai [ReadingDuration] karena wire
  /// mengirim `{ seconds, minutes, hours }` — angka yang sudah dibulatkan
  /// server, jadi klien tidak mengonversi sendiri.
  final ReadingDuration totalDuration;

  /// Posisi akhir sesi terakhir yang berakhir, atau `null` bila belum ada.
  final Position? lastReadPosition;

  /// Ayat setelah ujung terjauh sesi porsi — posisi lanjut baca.
  final Position? resumePosition;

  const RelaySlotSessionSummary({
    required this.sessionCount,
    required this.totalDuration,
    this.lastReadPosition,
    this.resumePosition,
  });

  /// Porsi ini sudah punya sesi tercatat.
  bool get hasSessions => sessionCount > 0;

  /// Menit total untuk ditampilkan — sudah dibulatkan server.
  int get totalDurationMinutes => totalDuration.minutes;

  @override
  List<Object?> get props => [
    sessionCount,
    totalDuration,
    lastReadPosition,
    resumePosition,
  ];
}
