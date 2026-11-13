/// Label domain pada kartu bagikan. Murni teks UI — bukan base URL.
const String kShareCardDomainLabel = 'https://qurafy.app';

/// Apa yang sedang dibagikan: satu ayat dari reader, atau ringkasan sesi
/// tilawah. Mengubah pilihan ini hanya mengubah blok isi kartu, bukan gayanya.
enum ShareCardSubject { verse, session }

/// Rasio kartu yang bisa dipilih. `baseWidth`/`baseHeight` adalah kanvas
/// desain tempat template disusun; preview tinggal menskalakan kanvas itu,
/// jadi layout tidak dihitung ulang per ukuran layar.
enum ShareCardRatio {
  feed('4:5', 4, 5, 340.0),
  story('9:16', 9, 16, 340.0),
  wide('16:9', 16, 9, 604.0);

  final String label;
  final int ratioWidth;
  final int ratioHeight;
  final double baseWidth;

  const ShareCardRatio(
    this.label,
    this.ratioWidth,
    this.ratioHeight,
    this.baseWidth,
  );

  double get aspectRatio => ratioWidth / ratioHeight;

  double get baseHeight => baseWidth * ratioHeight / ratioWidth;
}

/// Latar foto opsional di belakang kartu. `asset` null berarti kartu memakai
/// bahannya sendiri (putih / gelap sesuai gaya).
enum ShareCardBackdrop {
  none('Tanpa', null),
  kaaba("Ka'bah", 'assets/images/kaaba.jpg'),
  haram('Haram', 'assets/images/haram.jpg'),
  madinah('Madinah', 'assets/images/madinah.jpg'),
  payung('Payung', 'assets/images/payung.jpg'),
  masjid('Masjid', 'assets/images/masjid.jpg'),
  desert('Gurun', 'assets/images/desert.jpg'),
  gunung('Gunung', 'assets/images/gunung.jpg'),
  forest('Hutan', 'assets/images/forest.jpg'),
  sea('Laut', 'assets/images/sea.jpg'),
  malam('Malam', 'assets/images/malam.jpg');

  final String label;
  final String? asset;

  const ShareCardBackdrop(this.label, this.asset);
}

/// Font ayat yang bisa dipilih di layar kartu bagikan.
///
/// `key` sama dengan kunci preferensi font di settings, jadi gaya yang dipakai
/// kartu konsisten dengan reader. Teks Arab yang dipasok ke kartu juga mengikuti
/// font: IndoPak memakai varian teksnya sendiri (punya penanda waqf PUA),
/// sementara tiga font lain memakai teks imlaei yang aman untuk semuanya.
enum ShareCardFont {
  uthmanic('Uthmani', 'uthmanic'),
  amiri('Amiri', 'amiri'),
  scheherazade('Scheherazade', 'scheherazade'),
  indopak('IndoPak', 'indopak');

  final String label;
  final String key;

  const ShareCardFont(this.label, this.key);
}

/// Susunan kartu untuk **hasil tilawah** — tidak memakai tata letak kartu ayat.
///
/// Kartu ayat berpusat pada teks; kartu tilawah berpusat pada angka capaian.
/// Alat (warna, latar, rasio, elemen, font) tetap sama untuk keduanya.
enum ShareCardSessionStyle {
  ringkas('Ringkas'),
  sorot('Sorot'),
  lajur('Lajur'),
  pita('Pita'),
  lapis('Lapis'),
  tengah('Tengah'),
  malam('Malam'),
  ornamen('Ornamen');

  final String label;

  const ShareCardSessionStyle(this.label);
}

/// Palet gradasi untuk gaya kartu "Gradien".
///
/// Semua warna tetap dari palet Qurafy (hijau–hitam); yang berubah hanya
/// pasangan dan arahnya, jadi kartu tidak keluar dari design system.
enum ShareCardGradient {
  zamrud('Zamrud'),
  malam('Malam'),
  daun('Daun'),
  hijau('Hijau'),
  arang('Arang'),
  mawar('Mawar'),
  senja('Senja'),
  lavender('Lavender'),
  krem('Krem'),
  samudra('Samudra'),
  toska('Toska'),
  indigo('Indigo'),
  anggur('Anggur'),
  zaitun('Zaitun'),
  madu('Madu'),
  kapas('Kapas');

  final String label;

  const ShareCardGradient(this.label);
}

/// Satu angka capaian pada kartu (mis. "23 menit").
class ShareCardStat {
  final String value;
  final String label;

  const ShareCardStat(this.value, this.label);
}

/// Isi satu kartu bagikan.
///
/// Dua jenis kartu punya model sendiri-sendiri: kartu **ayat** berpusat pada
/// teks, kartu **hasil tilawah** berpusat pada capaian. Yang dibagi hanya
/// tanggal dan baris sumber, sehingga tidak ada lagi field kosong yang saling
/// menumpang (mis. teks ayat kosong di kartu tilawah).
sealed class ShareCardData {
  final String dateLabel;

  const ShareCardData({required this.dateLabel});

  /// Kalimat kecil di footer kartu.
  String get sourceLabel;

  /// Teks yang dikirim lewat aksi "Bagikan".
  String get shareText;
}

/// Kartu satu ayat: teks Arab + terjemahan.
final class ShareCardVerseData extends ShareCardData {
  final String surahName;
  final String surahNameArabic;
  final String surahNumber;
  final String verseLabel;
  final String arabicText;

  /// Varian teks Arab khusus IndoPak (punya penanda waqf sendiri). Kosong
  /// berarti kartu memakai [arabicText] untuk semua font.
  final String arabicTextIndopak;
  final String translation;
  final String positionLabel;

  const ShareCardVerseData({
    required this.surahName,
    required this.surahNameArabic,
    required this.surahNumber,
    required this.verseLabel,
    required this.arabicText,
    this.arabicTextIndopak = '',
    required this.translation,
    required this.positionLabel,
    required super.dateLabel,
  });

  @override
  String get sourceLabel => 'QS. $surahName · $surahNumber:$verseLabel';

  @override
  String get shareText => [
    if (arabicText.isNotEmpty) '﴿ $arabicText ﴾',
    sourceLabel,
    if (translation.isNotEmpty) translation,
  ].join('\n\n');

  /// Teks Arab yang cocok untuk [font]. IndoPak memakai varian teksnya sendiri
  /// supaya penanda waqf tidak tampil sebagai kotak/glif aneh di font lain.
  String arabicTextFor(ShareCardFont font) =>
      font == ShareCardFont.indopak && arabicTextIndopak.isNotEmpty
      ? arabicTextIndopak
      : arabicText;

  /// Salinan dengan teks Arab yang sudah dipilih untuk font aktif.
  ShareCardVerseData withArabicText(String arabic) => ShareCardVerseData(
    surahName: surahName,
    surahNameArabic: surahNameArabic,
    surahNumber: surahNumber,
    verseLabel: verseLabel,
    arabicText: arabic,
    arabicTextIndopak: arabicTextIndopak,
    translation: translation,
    positionLabel: positionLabel,
    dateLabel: dateLabel,
  );

  factory ShareCardVerseData.fromVerse({
    required String surahName,
    required String surahNameArabic,
    required String surahNumber,
    required String verseLabel,
    required String arabicText,
    String arabicTextIndopak = '',
    required String translation,
    required String positionLabel,
  }) {
    return ShareCardVerseData(
      surahName: surahName,
      surahNameArabic: surahNameArabic,
      surahNumber: surahNumber,
      verseLabel: verseLabel,
      arabicText: arabicText,
      arabicTextIndopak: arabicTextIndopak,
      translation: translation,
      positionLabel: positionLabel,
      dateLabel: _todayLabel(),
    );
  }
}

/// Kartu **hasil tilawah / capaian**: nama surah Arab, rentang bacaan, statistik.
final class ShareCardSessionData extends ShareCardData {
  final String surahName;
  final String surahNameArabic;
  final String surahNumber;
  final String verseLabel;

  /// Rentang bacaan sesi, mis. "An-Nisa 1 → An-Nisa 24".
  final String sessionRange;

  /// Angka capaian utama (mis. menit & halaman).
  final List<ShareCardStat> stats;

  /// Meta rencana: nama plan, hari ke berapa, dan streak. Semua opsional —
  /// bagian yang datanya tidak ada otomatis tidak ditampilkan.
  final String? planName;
  final int? dayNumber;
  final int? totalDays;
  final int? streakDays;

  final String positionLabel;

  @override
  final String sourceLabel;

  const ShareCardSessionData({
    this.surahName = '',
    this.surahNameArabic = '',
    this.surahNumber = '',
    this.verseLabel = '',
    this.sessionRange = '',
    this.stats = const [],
    this.planName,
    this.dayNumber,
    this.totalDays,
    this.streakDays,
    this.positionLabel = '',
    required this.sourceLabel,
    required super.dateLabel,
  });

  /// Baris meta ringkas: nama plan · hari xx/xx · streak (bila > 1).
  String? get metaText {
    final parts = <String>[
      ?(planName?.isNotEmpty ?? false ? planName : null),
      if (dayNumber != null && totalDays != null) 'Hari $dayNumber/$totalDays',
      if ((streakDays ?? 0) > 1) '$streakDays hari beruntun',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  String get shareText => [
    sourceLabel,
    ?metaText,
    if (sessionRange.isNotEmpty) sessionRange,
    if (stats.isNotEmpty)
      stats.map((stat) => '${stat.value} ${stat.label}').join(' · '),
  ].join('\n\n');

  /// Kartu ringkasan satu sesi tilawah yang baru selesai.
  factory ShareCardSessionData.fromSession({
    required int minutes,
    required int pages,
    required String surahName,
    required String surahNameArabic,
    required String surahNumber,
    required String verseLabel,
    required String positionLabel,
    String sessionRange = '',
    String? planName,
    int? dayNumber,
    int? totalDays,
    int? streakDays,
  }) {
    return ShareCardSessionData(
      surahName: surahName,
      surahNameArabic: surahNameArabic,
      surahNumber: surahNumber,
      verseLabel: verseLabel,
      sessionRange: sessionRange,
      stats: [
        ShareCardStat('$minutes', 'menit'),
        ShareCardStat('$pages', 'halaman'),
      ],
      planName: planName,
      dayNumber: dayNumber,
      totalDays: totalDays,
      streakDays: streakDays,
      positionLabel: positionLabel,
      sourceLabel: 'QS. $surahName · $surahNumber:$verseLabel',
      dateLabel: _todayLabel(),
    );
  }

  /// Kartu capaian khatam: hari yang tuntas, progres, dan streak.
  factory ShareCardSessionData.fromKhatam({
    required int daysDone,
    required int totalDays,
    required int percentCompleted,
    required int streakDays,
    String? planTitle,
  }) {
    return ShareCardSessionData(
      stats: [
        ShareCardStat('$daysDone', 'hari'),
        ShareCardStat('$percentCompleted%', 'progres'),
      ],
      planName: planTitle,
      dayNumber: daysDone,
      totalDays: totalDays,
      streakDays: streakDays,
      positionLabel: totalDays == 0 ? '-' : '$daysDone dari $totalDays hari',
      sourceLabel: planTitle == null || planTitle.isEmpty
          ? 'Khatam selesai'
          : 'Khatam · $planTitle',
      dateLabel: _todayLabel(),
    );
  }

  /// Kartu capaian **satu jadwal** (hari ini selesai) — bukan khatam penuh.
  factory ShareCardSessionData.fromScheduleDay({
    required int dayNumber,
    required int totalDays,
    required int percentCompleted,
    required int streakDays,
    String? planName,
  }) {
    return ShareCardSessionData(
      stats: [
        ShareCardStat('$dayNumber', 'hari ke'),
        ShareCardStat('$percentCompleted%', 'progres'),
      ],
      planName: planName,
      dayNumber: dayNumber,
      totalDays: totalDays,
      streakDays: streakDays,
      positionLabel: 'Hari $dayNumber dari $totalDays',
      sourceLabel: 'Jadwal hari ini selesai',
      dateLabel: _todayLabel(),
    );
  }
}

const List<String> _indonesianMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _todayLabel() {
  final now = DateTime.now();
  return '${now.day} ${_indonesianMonths[now.month - 1]} ${now.year}';
}

/// Data contoh untuk menilai seluruh gaya tanpa jaringan.
const ShareCardVerseData kDemoShareCardVerse = ShareCardVerseData(
  surahName: 'Al-Insyirah',
  surahNameArabic: 'الشرح',
  surahNumber: '94',
  verseLabel: '5–6',
  arabicText: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
  translation:
      'Maka sesungguhnya bersama kesulitan ada kemudahan. '
      'Sesungguhnya bersama kesulitan ada kemudahan.',
  positionLabel: 'Hal 596 · Juz 30',
  dateLabel: '12 November 2026',
);

const ShareCardSessionData kDemoShareCardSession = ShareCardSessionData(
  surahName: 'Al-Insyirah',
  surahNameArabic: 'الشرح',
  surahNumber: '94',
  verseLabel: '5–6',
  sessionRange: 'Al-Insyirah 5 → Al-Insyirah 6',
  stats: [
    ShareCardStat('25', 'menit'),
    ShareCardStat('4', 'halaman'),
    ShareCardStat('12', 'hari beruntun'),
  ],
  positionLabel: 'Hal 596 · Juz 30',
  sourceLabel: 'QS. Al-Insyirah · 94:5–6',
  dateLabel: '12 November 2026',
);
