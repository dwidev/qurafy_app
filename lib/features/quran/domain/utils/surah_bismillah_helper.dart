import '../entities/schedule_verses.dart';
import '../entities/verse.dart';

/// Aturan kapan header pemisah surah ditampilkan di layar baca (khatam plan,
/// juz, dan per-surah).
///
/// Semua **data** datang dari API backend: nama surah (`surahName`,
/// `surahNameArabic`) dan `bismillahPre` menempel di tiap ayat. Helper ini
/// hanya menyimpan **keputusan tampilan** (kapan header muncul), bukan sumber
/// data surah.
class SurahBismillahHelper {
  SurahBismillahHelper._();

  /// Basmalah dalam teks Uthmani standar.
  static const String bismillahText = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';

  /// Apakah header surah perlu disisipkan sebelum ayat pada [index].
  ///
  /// Header hanya muncul saat bacaan berpindah ke surah baru. Ayat pertama
  /// ([index] == 0) tidak dihitung sebagai perpindahan — header judul target
  /// sudah tampil di atas daftar, jadi menambah header lagi akan ganda.
  static bool isSurahTransition(List<Verse> verses, int index) {
    if (index <= 0 || index >= verses.length) return false;
    return verses[index].surahNumber != verses[index - 1].surahNumber;
  }

  /// Apakah baris basmalah perlu tampil untuk [verse] — murni dari flag
  /// `bismillahPre` API. Tanpa fallback: hanya `true` yang menampilkan
  /// basmalah, sehingga penentuan (termasuk pengecualian At-Taubah) ada di
  /// backend.
  static bool shouldShowBismillah(Verse verse) => verse.bismillahPre == true;

  /// Apakah [nextVerse] membuka surah baru dibandingkan ayat terakhir yang
  /// dibaca. Dipakai untuk kartu "ayat berikutnya" di batas target harian.
  static bool nextVerseStartsNewSurah(List<Verse> verses, NextVerse nextVerse) {
    if (verses.isEmpty) return false;
    return verses.last.surahNumber != nextVerse.surah;
  }

  /// Apakah basmalah perlu tampil pada kartu [nextVerse]: harus membuka surah
  /// baru dan `bismillahPre` dari API bernilai `true`.
  static bool shouldShowBismillahForNextVerse(
    List<Verse> verses,
    NextVerse nextVerse,
  ) {
    if (!nextVerseStartsNewSurah(verses, nextVerse)) return false;
    return nextVerse.bismillahPre == true;
  }
}
