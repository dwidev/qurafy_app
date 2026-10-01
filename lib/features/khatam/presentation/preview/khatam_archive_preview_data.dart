import 'package:flutter/foundation.dart';

@immutable
class KhatamArchivePositionPreview {
  const KhatamArchivePositionPreview({
    required this.page,
    required this.surahName,
    required this.verse,
  });

  final int? page;
  final String? surahName;
  final int? verse;
}

@immutable
class KhatamArchiveSessionPreview {
  const KhatamArchiveSessionPreview({
    required this.sessionNumber,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
  });

  final int sessionNumber;
  final KhatamArchivePositionPreview startPosition;
  final KhatamArchivePositionPreview endPosition;
  final String startedAt;
  final String? endedAt;
  final int? durationSeconds;
}

@immutable
class KhatamArchiveDayPreview {
  const KhatamArchiveDayPreview({
    required this.dayNumber,
    required this.scheduledDate,
    required this.startPosition,
    required this.endPosition,
    required this.status,
    required this.sessions,
  });

  final int dayNumber;
  final String scheduledDate;
  final KhatamArchivePositionPreview startPosition;
  final KhatamArchivePositionPreview endPosition;
  final String? status;
  final List<KhatamArchiveSessionPreview> sessions;
}

@immutable
class KhatamArchivePreview {
  const KhatamArchivePreview({
    required this.planId,
    required this.title,
    required this.startDate,
    required this.completedAt,
    required this.totalDays,
    required this.totalReadingSeconds,
    required this.pagesRead,
    required this.startPage,
    required this.startSurah,
    required this.startVerse,
    required this.startJuz,
    required this.startingSurahName,
    required this.adjustmentCount,
    this.readingDays = const [],
  });

  final String planId;
  final String title;
  final String startDate;
  final String completedAt;
  final int totalDays;
  final int totalReadingSeconds;
  final int pagesRead;
  final int startPage;
  final int startSurah;
  final int startVerse;
  final int startJuz;
  final String startingSurahName;
  final int? adjustmentCount;
  final List<KhatamArchiveDayPreview> readingDays;
}

const khatamArchivePreviewItems = <KhatamArchivePreview>[
  KhatamArchivePreview(
    planId: 'preview-ramadhan-2026',
    title: 'Khatam Ramadhan',
    startDate: '2026-09-06',
    completedAt: '2026-10-06T12:30:00Z',
    totalDays: 30,
    totalReadingSeconds: 45000,
    pagesRead: 604,
    startPage: 1,
    startSurah: 1,
    startVerse: 1,
    startJuz: 1,
    startingSurahName: 'Al-Fatihah',
    adjustmentCount: null,
    readingDays: [
      KhatamArchiveDayPreview(
        dayNumber: 1,
        scheduledDate: '2026-09-06',
        startPosition: KhatamArchivePositionPreview(
          page: 1,
          surahName: 'Al-Fatihah',
          verse: 1,
        ),
        endPosition: KhatamArchivePositionPreview(
          page: 21,
          surahName: 'Al-Baqarah',
          verse: 141,
        ),
        status: 'completed',
        sessions: [
          KhatamArchiveSessionPreview(
            sessionNumber: 1,
            startPosition: KhatamArchivePositionPreview(
              page: 1,
              surahName: 'Al-Fatihah',
              verse: 1,
            ),
            endPosition: KhatamArchivePositionPreview(
              page: 4,
              surahName: 'Al-Baqarah',
              verse: 25,
            ),
            startedAt: '2026-09-06T08:30:00Z',
            endedAt: '2026-09-06T08:40:00Z',
            durationSeconds: 600,
          ),
          KhatamArchiveSessionPreview(
            sessionNumber: 2,
            startPosition: KhatamArchivePositionPreview(
              page: 4,
              surahName: 'Al-Baqarah',
              verse: 26,
            ),
            endPosition: KhatamArchivePositionPreview(
              page: null,
              surahName: null,
              verse: null,
            ),
            startedAt: '2026-09-06T18:15:00Z',
            endedAt: null,
            durationSeconds: null,
          ),
        ],
      ),
      KhatamArchiveDayPreview(
        dayNumber: 2,
        scheduledDate: '2026-09-07',
        startPosition: KhatamArchivePositionPreview(
          page: 22,
          surahName: 'Al-Baqarah',
          verse: 142,
        ),
        endPosition: KhatamArchivePositionPreview(
          page: 42,
          surahName: "Ali 'Imran",
          verse: 91,
        ),
        status: null,
        sessions: [],
      ),
    ],
  ),
  KhatamArchivePreview(
    planId: 'preview-khatam-harian',
    title: 'Khatam Harian',
    startDate: '2026-07-01',
    completedAt: '2026-08-18T09:15:00Z',
    totalDays: 49,
    totalReadingSeconds: 72800,
    pagesRead: 598,
    startPage: 7,
    startSurah: 2,
    startVerse: 37,
    startJuz: 1,
    startingSurahName: 'Al-Baqarah',
    adjustmentCount: 2,
  ),
];
