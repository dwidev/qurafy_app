import '../domain/hifz_schedule.dart';

/// Data dummy untuk prototype UI mode hafalan.
///
/// shortcut: seluruh isi hardcoded di sini dan tidak menyentuh jaringan.
/// Diganti sumber data nyata (BLoC + repository + API) saat integrasi dimulai.
enum HifzWordStatus { correct, incorrect, skipped }

class HifzDemoWord {
  final String text;
  final HifzWordStatus status;

  const HifzDemoWord(this.text, this.status);
}

/// Rencana aktif contoh: Al-Mulk (30 ayat) dalam 30 hari, hari ini sudah masuk
/// hari ke-6 — cukup maju supaya timeline jadwal menampilkan campuran hari
/// selesai, hari ini, dan hari mendatang.
const int hifzDemoSurahNumber = 67;
const String hifzDemoSurahName = 'Al-Mulk';
const int hifzDemoTotalVerses = 30;
const int hifzDemoTargetDays = 30;
const int hifzDemoCurrentDay = 6;

final HifzSchedule hifzDemoSchedule = buildHifzSchedule(
  totalVerses: hifzDemoTotalVerses,
  targetDays: hifzDemoTargetDays,
);

HifzScheduleDay get hifzDemoToday =>
    hifzDemoSchedule.days[hifzDemoCurrentDay - 1];

/// Tempo yang bisa dipilih di layar buat rencana (dalam hari).
const List<int> hifzDurationOptions = [7, 30, 60, 90];

/// Ayat contoh Al-Mulk (1–7) untuk sesi, intro, dan timeline jadwal.
const Map<int, String> _hifzVerses = {
  1: 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
  2: 'الَّذِي خَلَقَ الْمَوْتَ وَالْحَيَاةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًا وَهُوَ الْعَزِيزُ الْغَفُورُ',
  3: 'الَّذِي خَلَقَ سَبْعَ سَمَاوَاتٍ طِبَاقًا ۖ مَا تَرَىٰ فِي خَلْقِ الرَّحْمَٰنِ مِنْ تَفَاوُتٍ ۖ فَارْجِعِ الْبَصَرَ هَلْ تَرَىٰ مِنْ فُطُورٍ',
  4: 'ثُمَّ ارْجِعِ الْبَصَرَ كَرَّتَيْنِ يَنْقَلِبْ إِلَيْكَ الْبَصَرُ خَاسِئًا وَهُوَ حَسِيرٌ',
  5: 'وَلَقَدْ زَيَّنَّا السَّمَاءَ الدُّنْيَا بِمَصَابِيحَ وَجَعَلْنَاهَا رُجُومًا لِلشَّيَاطِينِ ۖ وَأَعْتَدْنَا لَهُمْ عَذَابَ السَّعِيرِ',
  6: 'وَلِلَّذِينَ كَفَرُوا بِرَبِّهِمْ عَذَابُ جَهَنَّمَ ۖ وَبِئْسَ الْمَصِيرُ',
  7: 'إِذَا أُلْقُوا فِيهَا سَمِعُوا لَهَا شَهِيقًا وَهِيَ تَفُورُ',
};

const Map<int, String> _hifzTranslations = {
  1: 'Maha Suci Allah yang di tangan-Nya lah segala kerajaan, dan Dia Maha Kuasa atas segala sesuatu.',
  2: 'Yang menciptakan mati dan hidup, untuk menguji kamu, siapa di antara kamu yang lebih baik amalnya. Dan Dia Maha Perkasa, Maha Pengampun.',
  3: 'Yang menciptakan tujuh langit berlapis-lapis. Kamu sekali-kali tidak melihat pada ciptaan Tuhan Yang Maha Pemurah sesuatu yang tidak seimbang. Maka lihatlah berulang-ulang, adakah kamu melihat sesuatu yang cacat?',
  4: 'Kemudian pandanglah sekali lagi, niscaya penglihatanmu akan kembali kepadamu dengan tidak menemukan sesuatu cacat dan penglihatanmu itu pun dalam keadaan payah.',
  5: 'Sesungguhnya Kami telah menghiasi langit yang dekat dengan bintang-bintang, dan Kami jadikan bintang-bintang itu alat pelempar setan, dan Kami sediakan bagi mereka azab neraka yang menyala-nyala.',
  6: 'Dan orang-orang yang kufur kepada Tuhannya akan mendapat azab Jahanam. Dan itulah seburuk-buruknya tempat kembali.',
  7: 'Apabila mereka dilemparkan ke dalamnya, mereka mendengar suara neraka yang mengaum, dan neraka itu menggelegak.',
};

const Map<int, String> _hifzTransliterations = {
  1: "Tabārakal-lażī biyadihil-mulku wa huwa 'alā kulli syai'in qadīr",
  2:
      "Allażī khalaqal-mauta wal-ḥayāta liyabluwakum ayyukum aḥsanu 'amalā, "
      "wa huwal-'azīzul-gafūr",
};

String hifzDemoVerse(int ayah) => _hifzVerses[ayah] ?? _hifzVerses[1]!;

String hifzDemoTransliteration(int ayah) =>
    _hifzTransliterations[ayah] ?? _hifzTransliterations[1]!;

String hifzDemoTranslation(int ayah) =>
    _hifzTranslations[ayah] ?? _hifzTranslations[1]!;

const List<HifzDemoWord> _hifzWords1 = [
  HifzDemoWord('تَبَارَكَ', HifzWordStatus.correct),
  HifzDemoWord('الَّذِي', HifzWordStatus.correct),
  HifzDemoWord('بِيَدِهِ', HifzWordStatus.incorrect),
  HifzDemoWord('الْمُلْكُ', HifzWordStatus.correct),
  HifzDemoWord('وَهُوَ', HifzWordStatus.correct),
  HifzDemoWord('عَلَىٰ', HifzWordStatus.correct),
  HifzDemoWord('كُلِّ', HifzWordStatus.correct),
  HifzDemoWord('شَيْءٍ', HifzWordStatus.skipped),
  HifzDemoWord('قَدِيرٌ', HifzWordStatus.correct),
];

const List<HifzDemoWord> _hifzWords2 = [
  HifzDemoWord('الَّذِي', HifzWordStatus.correct),
  HifzDemoWord('خَلَقَ', HifzWordStatus.correct),
  HifzDemoWord('الْمَوْتَ', HifzWordStatus.correct),
  HifzDemoWord('وَالْحَيَاةَ', HifzWordStatus.correct),
  HifzDemoWord('لِيَبْلُوَكُمْ', HifzWordStatus.correct),
  HifzDemoWord('أَيُّكُمْ', HifzWordStatus.correct),
  HifzDemoWord('أَحْسَنُ', HifzWordStatus.incorrect),
  HifzDemoWord('عَمَلًا', HifzWordStatus.correct),
  HifzDemoWord('وَهُوَ', HifzWordStatus.correct),
  HifzDemoWord('الْعَزِيزُ', HifzWordStatus.correct),
  HifzDemoWord('الْغَفُورُ', HifzWordStatus.skipped),
];

List<HifzDemoWord> hifzDemoWords(int ayah) =>
    ayah == 2 ? _hifzWords2 : _hifzWords1;

/// Surah populer yang ditawarkan saat membuat rencana (nomor surah).
const List<int> hifzPopularSurahs = [67, 36, 55, 56, 18, 78, 1, 114];

/// Tingkat penguasaan satu surah yang sudah dihafal.
enum HifzMastery { hafal, murajaah }

/// Surah yang sudah dihafal — dipakai keadaan "ada riwayat" di layar rencana.
class HifzMemorizedSurah {
  final int surahNumber;

  /// Jumlah ayat yang sudah dihafal dalam surah ini.
  final int memorizedVerses;

  final HifzMastery mastery;

  const HifzMemorizedSurah({
    required this.surahNumber,
    required this.memorizedVerses,
    required this.mastery,
  });
}

/// Satu entri riwayat rencana hafalan yang sudah selesai.
class HifzHistoryEntry {
  final String title;
  final DateTime completedAt;
  final int verses;

  const HifzHistoryEntry({
    required this.title,
    required this.completedAt,
    required this.verses,
  });
}

/// Data dummy surah yang sudah dihafal user.
const List<HifzMemorizedSurah> hifzDemoMemorizedSurahs = [
  HifzMemorizedSurah(
    surahNumber: 67,
    memorizedVerses: 30,
    mastery: HifzMastery.hafal,
  ),
  HifzMemorizedSurah(
    surahNumber: 78,
    memorizedVerses: 40,
    mastery: HifzMastery.murajaah,
  ),
  HifzMemorizedSurah(
    surahNumber: 1,
    memorizedVerses: 7,
    mastery: HifzMastery.hafal,
  ),
  HifzMemorizedSurah(
    surahNumber: 112,
    memorizedVerses: 4,
    mastery: HifzMastery.hafal,
  ),
];

/// Data dummy riwayat rencana hafalan yang sudah selesai.
final List<HifzHistoryEntry> hifzDemoHistory = [
  HifzHistoryEntry(
    title: 'Al-Mulk',
    completedAt: DateTime(2026, 11, 12),
    verses: 30,
  ),
  HifzHistoryEntry(
    title: 'An-Naba',
    completedAt: DateTime(2026, 11, 3),
    verses: 40,
  ),
  HifzHistoryEntry(
    title: 'Juz 30',
    completedAt: DateTime(2026, 10, 20),
    verses: 37,
  ),
];
