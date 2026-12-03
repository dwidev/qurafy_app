import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../domain/entities/share_card_data.dart';
import '../../khatam/domain/entities/khatam_schedule_share_summary.dart';

/// Mengubah ringkasan jadwal dari server (`docs/api-contract.md` §3.19 /
/// §3.20.23) menjadi isi kartu bagikan.
///
/// Satu-satunya tempat pemetaan ini tinggal, supaya kartu personal dan porsi
/// Khatam Bareng tampil dengan aturan yang sama: menit dari server, halaman
/// dihitung dari rentang posisi, dan label sumber mengikuti posisi akhir.
///
/// Untuk jadwal yang belum tuntas, "posisi akhir" adalah `lastReadPosition`,
/// bukan target `endPosition` — target baru jujur disebut selesai saat status
/// jadwal memang `completed`/`done`.
ShareCardSessionData shareCardSessionFromSummary(
  KhatamScheduleShareSummary summary,
  AppLocalizations l10n,
) {
  final start = summary.startPosition;
  final end = summary.shareEndPosition;

  return ShareCardSessionData.fromSession(
    minutes: summary.totalDurationMinutes ?? 0,
    pages: (end.page - start.page).abs() + 1,
    surahName: end.surahNameId,
    surahNameArabic: end.surahNameArabic,
    surahNumber: '${end.surah}',
    verseLabel: '${end.verse}',
    positionLabel: '${end.surahNameId} · ${end.surah}:${end.verse}',
    sessionRange:
        '${start.surahNameId} ${start.surah}:${start.verse} → '
        '${end.surahNameId} ${end.surah}:${end.verse}',
    planName: summary.sourceName,
    minutesLabel: l10n.shareCardStatMinutes,
    pagesLabel: l10n.shareCardStatPages,
    dayNumber: summary.dayNumber,
  );
}
