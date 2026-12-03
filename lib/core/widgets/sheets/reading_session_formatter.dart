import 'package:flutter/widgets.dart';

import '../../extensions/context_extension.dart';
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
  static String positionText(Position? position, {BuildContext? context}) {
    if (position == null) return '-';
    final l10n = context?.l10n;
    final surah = position.surahNameId.isNotEmpty
        ? position.surahNameId
        : (l10n?.coreAyahFallback ?? 'Ayat');
    if (l10n != null) {
      return l10n.coreSessionPositionLabel(
        position.page,
        surah,
        position.verse,
      );
    }
    return 'Hal ${position.page} ($surah: ${position.verse})';
  }

  /// `2 Sesi Tercatat • 13 mnt (Terakhir: Al-Baqarah: 33)` — teks baris ringkasan
  /// sesi di kartu jadwal, dipakai Khatam personal dan Khatam Bareng.
  static String summaryLabel({
    required int sessionCount,
    required int totalDurationMinutes,
    Position? lastReadPosition,
    BuildContext? context,
  }) {
    final l10n = context?.l10n;
    final last = lastReadPosition;
    final String lastText;
    if (last == null) {
      lastText = '';
    } else {
      final lastSurah = last.surahNameId.isNotEmpty
          ? last.surahNameId
          : (l10n?.coreAyahFallback ?? 'Ayat');
      lastText = l10n != null
          ? l10n.coreSessionLastPositionSuffix(lastSurah, last.verse)
          : ' (Terakhir: $lastSurah: ${last.verse})';
    }
    if (l10n != null) {
      return l10n.coreSessionSummaryLabel(
        sessionCount,
        totalDurationMinutes,
        lastText,
      );
    }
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
    BuildContext? context,
  }) {
    return ReadingSessionItem(
      sessionNumber: number,
      timeRange: timeRange(startedAt, endedAt),
      durationMinutes: durationMinutes,
      startPositionText: positionText(start, context: context),
      endPositionText: positionText(end, context: context),
    );
  }
}
