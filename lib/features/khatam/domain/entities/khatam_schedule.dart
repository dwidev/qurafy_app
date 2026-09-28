import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../../core/data/quran_data.dart';
import 'reading_position.dart';
import 'reading_session.dart';
import 'complete_schedule_result.dart';
import 'schedule_reflection.dart';

class KhatamSchedule extends Equatable {
  final String id;
  final String planId;
  final int dayNumber;
  final DateTime scheduledDate;
  final ReadingPosition startPosition;
  final ReadingPosition endPosition;

  /// `completed` | `missed` | `today` | `upcoming` | `paused`, atau null.
  /// `paused` adalah status turunan dari rentang jeda rencana — server tidak
  /// pernah menyimpannya sebagai status jadwal.
  final String? status;
  final int? verseCount;
  final String? estimatedReading;
  final bool isLocked;
  final String? lockReason;

  /// Mode Jeda: hari yang berada di dalam rentang jeda rencana.
  final bool isPaused;
  final DateTime? pausedUntil;
  final SessionSummary? sessionSummary;
  final List<ReadingSession> sessions;
  final ScheduleReflection? reflection;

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
    this.isLocked = false,
    this.lockReason,
    this.isPaused = false,
    this.pausedUntil,
    this.sessionSummary,
    this.sessions = const [],
    this.reflection,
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
    bool? isLocked,
    String? lockReason,
    bool? isPaused,
    DateTime? pausedUntil,
    ValueGetter? sessionSummary,
    List<ReadingSession>? sessions,
    ScheduleReflection? reflection,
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
      isLocked: isLocked ?? this.isLocked,
      lockReason: lockReason ?? this.lockReason,
      isPaused: isPaused ?? this.isPaused,
      pausedUntil: pausedUntil ?? this.pausedUntil,
      sessionSummary: sessionSummary != null
          ? sessionSummary()
          : this.sessionSummary,
      sessions: sessions ?? this.sessions,
      reflection: reflection ?? this.reflection,
    );
  }

  bool get isCompleted => status == 'completed';
  bool get isMissed => status == 'missed';
  bool get isUpcoming => status == 'upcoming';
  bool get isPausedDay => isPaused || status == 'paused';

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

  ReadingPosition get resumePosition {
    if (hasSessions &&
        lastReadPosition != null &&
        lastReadPosition!.verse != null) {
      final lastVerse = lastReadPosition!.verse!;
      final endVerse = endPosition.verse ?? lastVerse;
      final nextVerse = lastVerse < endVerse ? lastVerse + 1 : lastVerse;

      return ReadingPosition(
        page: lastReadPosition!.page ?? startPosition.page,
        surah: lastReadPosition!.surah ?? startPosition.surah,
        verse: nextVerse,
        juz: lastReadPosition!.juz ?? startPosition.juz,
        surahName: lastReadPosition!.surahName ?? startPosition.surahName,
      );
    }
    return startPosition;
  }

  String get formattedResumeVerseRange {
    if (!hasSessions || lastReadPosition == null) {
      return formattedVerseRange;
    }
    final resume = resumePosition;
    final resumeSurahName =
        resume.surahName ??
        (resume.surah != null && resume.surah! >= 1 && resume.surah! <= 114
            ? quranSurahs[resume.surah! - 1].name
            : 'Al-Fatihah');

    final endSurahName =
        endPosition.surahName ??
        (endPosition.surah != null &&
                endPosition.surah! >= 1 &&
                endPosition.surah! <= 114
            ? quranSurahs[endPosition.surah! - 1].name
            : resumeSurahName);

    final resumeVerse = resume.verse ?? 1;
    final endVerse = endPosition.verse ?? 1;

    final isSameSurah = (resume.surah != null && endPosition.surah != null)
        ? resume.surah == endPosition.surah
        : resumeSurahName == endSurahName;

    if (isSameSurah) {
      return '$resumeSurahName $resumeVerse → $endVerse';
    } else {
      return '$resumeSurahName $resumeVerse → $endSurahName $endVerse';
    }
  }

  int get targetPagesCount =>
      ((endPosition.page ?? 1) - (startPosition.page ?? 1)) + 1;

  String get formattedArabicSurahName {
    final startSurahNum = startPosition.surah;
    final endSurahNum = endPosition.surah;

    final startArabic =
        (startSurahNum != null && startSurahNum >= 1 && startSurahNum <= 114)
        ? quranSurahs[startSurahNum - 1].arabicName
        : null;

    final endArabic =
        (endSurahNum != null && endSurahNum >= 1 && endSurahNum <= 114)
        ? quranSurahs[endSurahNum - 1].arabicName
        : null;

    if (startArabic != null && endArabic != null && startArabic != endArabic) {
      return "$startArabic - $endArabic";
    }

    return startArabic ?? endArabic ?? "";
  }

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
    isLocked,
    lockReason,
    isPaused,
    pausedUntil,
    sessionSummary,
    sessions,
    reflection,
  ];
}

extension KhatamScheduleMutationX on KhatamSchedule {
  KhatamSchedule applyReadingSession(ReadingSession session) {
    if (id != session.scheduleId) return this;

    final prevSummary = sessionSummary;
    final newCount = (prevSummary?.sessionCount ?? sessions.length) + 1;
    final newDurationSeconds =
        (prevSummary?.totalDurationSeconds ??
            sessions.fold<int>(0, (sum, s) => sum + s.durationSeconds)) +
        session.durationSeconds;

    final updatedSummary = SessionSummary(
      sessionCount: newCount,
      totalDurationSeconds: newDurationSeconds,
      lastReadPosition: session.endPosition,
    );

    return copyWith(
      sessionSummary: () => updatedSummary,
      sessions: [...sessions, session],
    );
  }

  KhatamSchedule applyScheduleCompleted(CompleteScheduleResult result) {
    if (id != result.scheduleId) return this;

    final updatedSummary = SessionSummary(
      sessionCount: sessionCount > 0 ? sessionCount : 1,
      totalDurationSeconds: sessionSummary?.totalDurationSeconds ?? 0,
      lastReadPosition: endPosition,
    );

    return copyWith(
      status: result.status,
      sessionSummary: () => updatedSummary,
      reflection: result.reflection ?? reflection,
    );
  }
}
