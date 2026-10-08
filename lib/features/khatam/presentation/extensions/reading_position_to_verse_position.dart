import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/verse_position.dart';

/// Mengkonversi [ReadingPosition] (model pembaca individual) ke
/// [VersePosition] (model Khatam Bareng).
///
/// Nama surah Latin dan Arab diambil dari `quranSurahs` bila tidak tersedia
/// di [ReadingPosition.surahName]. Jika `surah` tidak valid, default ke
/// Surat Al-Fatihah supaya entitas tetap konstruktif.
VersePosition toVersePosition(ReadingPosition position) {
  final surahNumber = position.surah ?? 1;
  final surahModel = _lookupSurah(surahNumber);

  return VersePosition(
    surah: surahNumber,
    verse: position.verse ?? 1,
    surahNameId: position.surahName ?? surahModel.name,
    surahNameArabic: surahModel.arabicName,
    juz: position.juz,
    page: position.page,
  );
}

SurahModel _lookupSurah(int surahNumber) {
  if (surahNumber >= 1 && surahNumber <= quranSurahs.length) {
    return quranSurahs[surahNumber - 1];
  }
  return quranSurahs.first;
}
