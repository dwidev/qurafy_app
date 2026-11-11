import '../../../features/quran/domain/entities/position.dart';
import 'reading_session_models.dart';

/// Pemetaan sesi → [ReadingSessionItem] dipakai bersama Khatam personal dan
/// Khatam Bareng.
///
/// Kedua fitur menerima tipe sesi yang sama (`ReadingSession`), sehingga baris
/// yang ditampilkan sheet juga sama.
/// Menaruh pemetaan di sini mencegah dua salinan format yang bisa menyimpang —
/// mis. beda gaya "Hal 3 (Al-Baqarah: 21)" di antara produk.
class ReadingSessionFormatter {
  const ReadingSessionFormatter._();

  /// `08:00 – 08:10`, atau `08:00` bila sesi belum ditutup.
  static String timeRange(DateTime startedAt, DateTime? endedAt) {
    final start =
        '${startedAt.hour.toString().padLeft(2, '0')}:'
        '${startedAt.minute.toString().padLeft(2, '0')}';
    if (endedAt == null) return start;
    final end =
        '${endedAt.hour.toString().padLeft(2, '0')}:'
        '${endedAt.minute.toString().padLeft(2, '0')}';
    return '$start – $end';
  }

  /// `Hal 3 (Al-Baqarah: 21)`. Nama surah kosong → "Ayat"; posisi hilang → "-".
  static String positionText(Position? position) {
    if (position == null) return '-';
    final surah = position.surahNameId.isNotEmpty
        ? position.surahNameId
        : 'Ayat';
    return 'Hal ${position.page} ($surah: ${position.verse})';
  }

  /// `2 Sesi Tercatat • 13 mnt (Terakhir: Al-Baqarah: 33)` — teks baris ringkasan
  /// sesi di kartu jadwal, dipakai Khatam personal dan Khatam Bareng.
  static String summaryLabel({
    required int sessionCount,
    required int totalDurationMinutes,
    Position? lastReadPosition,
  }) {
    final last = lastReadPosition;
    final lastText = last == null
        ? ''
        : ' (Terakhir: ${last.surahNameId.isNotEmpty ? last.surahNameId : 'Ayat'}: ${last.verse})';
    return '$sessionCount Sesi Tercatat • $totalDurationMinutes mnt$lastText';
  }

  /// Satu baris siap tampil dari data mentah sesi.
  static ReadingSessionItem item({
    required int number,
    required DateTime startedAt,
    DateTime? endedAt,
    required int durationMinutes,
    Position? start,
    Position? end,
  }) {
    return ReadingSessionItem(
      sessionNumber: number,
      timeRange: timeRange(startedAt, endedAt),
      durationMinutes: durationMinutes,
      startPositionText: positionText(start),
      endPositionText: positionText(end),
    );
  }
}
