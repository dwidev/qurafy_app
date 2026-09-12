import 'package:equatable/equatable.dart';

import '../../../../core/data/quran_data.dart';
import 'reading_position.dart';
import 'reading_session.dart';

class KhatamSchedule extends Equatable {
  final String id;
  final String planId;
  final int dayNumber;
  final DateTime scheduledDate;
  final ReadingPosition startPosition;
  final ReadingPosition endPosition;
  final String? status; // 'completed', 'missed', or null
  final int? verseCount;
  final String? estimatedReading;
  final SessionSummary? sessionSummary;
  final List<ReadingSession> sessions;

  const KhatamSchedule({
    required this.id,
    required this.planId,
    required this.dayNumber,
    required this.scheduledDate,
    required this.startPosition,
    required this.endPosition,
    this.status,
    this.verseCount,
    this.estimatedReading,
    this.sessionSummary,
    this.sessions = const [],
  });

  KhatamSchedule copyWith({
    String? id,
    String? planId,
    int? dayNumber,
    DateTime? scheduledDate,
    ReadingPosition? startPosition,
    ReadingPosition? endPosition,
    String? status,
    int? verseCount,
    String? estimatedReading,
    SessionSummary? sessionSummary,
    List<ReadingSession>? sessions,
  }) {
    return KhatamSchedule(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      dayNumber: dayNumber ?? this.dayNumber,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      startPosition: startPosition ?? this.startPosition,
      endPosition: endPosition ?? this.endPosition,
      status: status ?? this.status,
      verseCount: verseCount ?? this.verseCount,
      estimatedReading: estimatedReading ?? this.estimatedReading,
      sessionSummary: sessionSummary ?? this.sessionSummary,
      sessions: sessions ?? this.sessions,
    );
  }

  bool get isCompleted => status == 'completed';
  bool get isMissed => status == 'missed';

  bool get hasSessions =>
      (sessionSummary != null && sessionSummary!.sessionCount > 0) ||
      sessions.isNotEmpty;

  int get sessionCount => sessionSummary?.sessionCount ?? sessions.length;

  int get totalSessionMinutes => sessionSummary != null
      ? sessionSummary!.totalDurationMinutes
      : (sessions.fold<int>(0, (sum, s) => sum + s.durationSeconds) / 60)
            .ceil();

  ReadingPosition? get lastReadPosition =>
      sessionSummary?.lastReadPosition ??
      (sessions.isNotEmpty ? sessions.last.endPosition : null);

  int get targetPagesCount =>
      ((endPosition.page ?? 1) - (startPosition.page ?? 1)) + 1;

  String get formattedVerseRange {
    final startSurahName =
        startPosition.surahName ??
        (startPosition.surah != null &&
                startPosition.surah! >= 1 &&
                startPosition.surah! <= 114
            ? quranSurahs[startPosition.surah! - 1].name
            : 'Al-Fatihah');

    final endSurahName =
        endPosition.surahName ??
        (endPosition.surah != null &&
                endPosition.surah! >= 1 &&
                endPosition.surah! <= 114
            ? quranSurahs[endPosition.surah! - 1].name
            : startSurahName);

    final startVerse = startPosition.verse ?? 1;
    final endVerse = endPosition.verse ?? 1;

    final isSameSurah =
        (startPosition.surah != null && endPosition.surah != null)
        ? startPosition.surah == endPosition.surah
        : startSurahName == endSurahName;

    if (isSameSurah) {
      return '$startSurahName $startVerse → $endVerse';
    } else {
      return '$startSurahName $startVerse → $endSurahName $endVerse';
    }
  }

  @override
  List<Object?> get props => [
    id,
    planId,
    dayNumber,
    scheduledDate,
    startPosition,
    endPosition,
    status,
    verseCount,
    estimatedReading,
    sessionSummary,
    sessions,
  ];
}
