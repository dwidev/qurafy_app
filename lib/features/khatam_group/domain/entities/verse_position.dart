import 'package:equatable/equatable.dart';

/// Posisi surah/ayat di dalam mushaf.
///
/// Dipakai oleh `RelaySlot.start`/`.end` **dan** `MemberReading.start`/`.end`
/// (`docs/api-contract.md` §3.20.0), supaya kartu bisa menampilkan nama surah
/// Latin + Arab, halaman, juz, dan jumlah ayat **tanpa** mem-parsing label
/// `verseRange`.
///
/// `start.surah != end.surah` menandai rentang yang menyeberang surah.
class VersePosition extends Equatable {
  /// Nomor surah (1–114).
  final int surah;

  /// Nomor ayat di dalam surah itu.
  final int verse;

  /// Nama surah Latin, mis. `"Al-Baqarah"`.
  final String surahNameId;

  /// Nama surah Arab, mis. `"البقرة"`. Ditampilkan RTL.
  final String surahNameArabic;

  /// Juz posisi ini, bila diketahui.
  final int? juz;

  /// Halaman mushaf posisi ini, bila diketahui.
  final int? page;

  const VersePosition({
    required this.surah,
    required this.verse,
    required this.surahNameId,
    required this.surahNameArabic,
    this.juz,
    this.page,
  });

  @override
  List<Object?> get props => [
    surah,
    verse,
    surahNameId,
    surahNameArabic,
    juz,
    page,
  ];
}
