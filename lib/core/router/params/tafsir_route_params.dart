import '../../../features/quran/domain/entities/verse.dart';
import '../../data/quran_data.dart';
import '../../localization/app_language.dart';

/// Data ayat yang dibawa ke ruang tafsir.
///
/// Teks ayat ikut dioper lewat `extra` supaya ruang tafsir tidak perlu
/// memanggil ulang API hanya untuk satu ayat. Konsekuensinya rute ini belum
/// bisa dibuka dari tautan luar.
///
/// shortcut: hanya bisa dibuka dari dalam aplikasi (butuh `extra`), tambah
/// fetch by verse key kalau tafsir perlu deep link.
class TafsirRouteParams {
  final int surah;
  final int ayah;
  final String surahName;
  final String surahNameArabic;
  final int juz;
  final String verseText;
  final String translation;

  const TafsirRouteParams({
    required this.surah,
    required this.ayah,
    this.surahName = '',
    this.surahNameArabic = '',
    this.juz = 1,
    this.verseText = '',
    this.translation = '',
  });

  /// Nama surah siap tampil.
  ///
  /// Ayat dari reader tidak selalu membawa `surahName`, jadi namanya diambil
  /// dari katalog lokal 114 surah saat field itu kosong.
  String get displaySurahName {
    if (surahName.isNotEmpty) return surahName;
    if (surah < 1 || surah > quranSurahs.length) return 'QS $surah';
    return quranSurahs[surah - 1].name;
  }

  factory TafsirRouteParams.fromVerse(
    Verse verse, {
    required AppLanguage language,
  }) {
    return TafsirRouteParams(
      surah: verse.surahNumber,
      ayah: verse.verseNumber,
      surahName: verse.surahName ?? '',
      surahNameArabic: verse.surahNameArabic ?? '',
      juz: verse.juzNumber,
      verseText: verse.textForFont(null),
      translation: verse.translationIndo(language),
    );
  }
}
