import '../../../../core/data/quran_data.dart';
import '../../../quran/domain/entities/quran_metadata.dart';

enum KhatamStartMode { juz, surahAyat, halaman }

class KhatamPlanSummaryResult {
  final String description;
  final double pagesPerDay;
  final int versesPerDay;
  final int remainingPages;
  final int remainingVerses;

  const KhatamPlanSummaryResult({
    required this.description,
    required this.pagesPerDay,
    required this.versesPerDay,
    required this.remainingPages,
    required this.remainingVerses,
  });
}

class KhatamPlanCalculator {
  const KhatamPlanCalculator._();

  static const List<int> defaultJuzStartPages = [
    1,
    22,
    42,
    62,
    82,
    102,
    121,
    142,
    162,
    182,
    201,
    222,
    242,
    262,
    282,
    302,
    322,
    342,
    362,
    382,
    402,
    422,
    442,
    462,
    482,
    502,
    522,
    542,
    562,
    582,
  ];

  static const int defaultTotalPages = 604;
  static const int defaultTotalVerses = 6236;

  static int getJuzForPage(int page, {QuranMetadata? metadata}) {
    final juzList = metadata?.juzList;
    if (juzList != null && juzList.isNotEmpty) {
      for (int i = juzList.length - 1; i >= 0; i--) {
        if (page >= juzList[i].startPage) {
          return juzList[i].juz;
        }
      }
      return 1;
    }

    for (int i = defaultJuzStartPages.length - 1; i >= 0; i--) {
      if (page >= defaultJuzStartPages[i]) {
        return i + 1;
      }
    }
    return 1;
  }

  static int getJuzStartPage(int juz, {QuranMetadata? metadata}) {
    final clampedJuz = juz.clamp(1, 30);
    final juzList = metadata?.juzList;
    if (juzList != null && juzList.length >= clampedJuz) {
      return juzList[clampedJuz - 1].startPage;
    }
    return defaultJuzStartPages[clampedJuz - 1];
  }

  static KhatamPlanSummaryResult calculateSummary({
    required KhatamStartMode startMode,
    required int totalDays,
    int selectedJuz = 1,
    int selectedSurah = 1,
    int selectedVerse = 1,
    int selectedPage = 1,
    QuranMetadata? metadata,
  }) {
    final safeTotalDays = totalDays <= 0 ? 1 : totalDays;
    final totalPages = metadata?.totalPages ?? defaultTotalPages;
    final totalVerses = metadata?.totalVerses ?? defaultTotalVerses;

    String startPointText = '';
    int remainingPages = totalPages;
    int remainingVerses = totalVerses;

    switch (startMode) {
      case KhatamStartMode.juz:
        final safeJuz = selectedJuz.clamp(1, 30);
        startPointText = 'Juz $safeJuz sampai 30';
        final startPage = getJuzStartPage(safeJuz, metadata: metadata);
        remainingPages = (totalPages - startPage + 1).clamp(1, totalPages);

        if (metadata?.juzList != null && metadata!.juzList.length >= safeJuz) {
          final globalIdx = metadata.juzList[safeJuz - 1].globalVerseIndex;
          remainingVerses = (totalVerses - globalIdx + 1).clamp(1, totalVerses);
        } else {
          remainingVerses = ((remainingPages / totalPages) * totalVerses)
              .round()
              .clamp(1, totalVerses);
        }
        break;

      case KhatamStartMode.surahAyat:
        final safeSurah = selectedSurah.clamp(1, 114);
        final surahModel =
            quranSurahs[(safeSurah - 1).clamp(0, quranSurahs.length - 1)];
        final safeVerse = selectedVerse.clamp(1, surahModel.totalVerses);
        startPointText =
            'QS. ${surahModel.name} [$safeSurah]:$safeVerse sampai akhir';

        int versesBefore = 0;
        if (metadata?.surahList != null &&
            metadata!.surahList.length >= safeSurah) {
          for (int i = 0; i < safeSurah - 1; i++) {
            versesBefore += metadata.surahList[i].totalVerses;
          }
        } else {
          for (int i = 0; i < safeSurah - 1; i++) {
            versesBefore += quranSurahs[i].totalVerses;
          }
        }
        versesBefore += (safeVerse - 1);

        remainingVerses = (totalVerses - versesBefore).clamp(1, totalVerses);
        remainingPages = ((remainingVerses / totalVerses) * totalPages)
            .ceil()
            .clamp(1, totalPages);
        break;

      case KhatamStartMode.halaman:
        final safePage = selectedPage.clamp(1, totalPages);
        startPointText = 'Halaman $safePage sampai $totalPages';
        remainingPages = (totalPages - safePage + 1).clamp(1, totalPages);
        remainingVerses = ((remainingPages / totalPages) * totalVerses)
            .round()
            .clamp(1, totalVerses);
        break;
    }

    final pagesPerDay = remainingPages / safeTotalDays;
    final versesPerDay = (remainingVerses / safeTotalDays).round();
    final pagesPerDayStr = pagesPerDay.toStringAsFixed(1);

    final description =
        'Rencana ini menjadwalkan khatam dari $startPointText selama $safeTotalDays hari. Target bacaan harian Anda adalah sekitar $pagesPerDayStr halaman per hari (~$versesPerDay ayat/hari).';

    return KhatamPlanSummaryResult(
      description: description,
      pagesPerDay: pagesPerDay,
      versesPerDay: versesPerDay,
      remainingPages: remainingPages,
      remainingVerses: remainingVerses,
    );
  }
}
