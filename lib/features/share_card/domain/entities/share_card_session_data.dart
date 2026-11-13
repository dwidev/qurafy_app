part of 'share_card_data.dart';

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
    kShareCardFooter,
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
      dateLabel: shareCardTodayLabel(),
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
      dateLabel: shareCardTodayLabel(),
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
      dateLabel: shareCardTodayLabel(),
    );
  }
}
