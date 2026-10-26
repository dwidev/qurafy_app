import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/utils/reading_duration.dart';
import '../../../quran/domain/entities/position.dart';
import 'reading_session.dart';
import 'complete_schedule_result.dart';
import 'schedule_reflection.dart';

class KhatamSchedule extends Equatable {
  final String id;
  final String planId;
  final int dayNumber;
  final DateTime scheduledDate;
  final Position startPosition;
  final Position endPosition;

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
    Position? startPosition,
    Position? endPosition,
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

  /// Total menit sesi pada schedule ini — **selalu** dari server.
  ///
  /// `sessionSummary.totalDuration.minutes` sudah dibulatkan backend. Klien
  /// tidak menghitung `round(seconds / 60)` sendiri: angka turunan lokal bisa
  /// berbeda dari yang tampil di rekap harian, analitik, dan halaman arsip
  /// untuk durasi yang sama.
  ///
  /// Bila server tidak mengirim `sessionSummary` (belum ada sesi), hasilnya 0.
  int get totalSessionMinutes => sessionSummary?.totalDuration.minutes ?? 0;

  Position? get lastReadPosition =>
      sessionSummary?.lastReadPosition ??
      (sessions.isNotEmpty ? sessions.last.endPosition : null);

  Position get resumePosition {
    if (hasSessions &&
        lastReadPosition != null &&
        lastReadPosition!.verse > 0) {
      final lastVerse = lastReadPosition!.verse;
      final endVerse = endPosition.verse > 0 ? endPosition.verse : lastVerse;
      final nextVerse = lastVerse < endVerse ? lastVerse + 1 : lastVerse;

      return Position(
        page: lastReadPosition!.page,
        surah: lastReadPosition!.surah,
        verse: nextVerse,
        juz: lastReadPosition!.juz,
        surahNameId: lastReadPosition!.surahNameId,
        surahNameArabic: lastReadPosition!.surahNameArabic,
      );
    }
    return startPosition;
  }

  String get formattedResumeVerseRange {
    if (!hasSessions || lastReadPosition == null) {
      return formattedVerseRange;
    }
    final resume = resumePosition;
    final resumeSurahName = resume.surahNameId.isNotEmpty
        ? resume.surahNameId
        : (resume.surah >= 1 && resume.surah <= 114
              ? quranSurahs[resume.surah - 1].name
              : 'Al-Fatihah');

    final endSurahName = endPosition.surahNameId.isNotEmpty
        ? endPosition.surahNameId
        : (endPosition.surah >= 1 && endPosition.surah <= 114
              ? quranSurahs[endPosition.surah - 1].name
              : resumeSurahName);

    final resumeVerse = resume.verse > 0 ? resume.verse : 1;
    final endVerse = endPosition.verse > 0 ? endPosition.verse : 1;

    final isSameSurah =
        resume.surah == endPosition.surah || resumeSurahName == endSurahName;

    if (isSameSurah) {
      return '$resumeSurahName $resumeVerse → $endVerse';
    } else {
      return '$resumeSurahName $resumeVerse → $endSurahName $endVerse';
    }
  }

  int get targetPagesCount => (endPosition.page - startPosition.page) + 1;

  String get formattedArabicSurahName {
    final startSurahNum = startPosition.surah;
    final endSurahNum = endPosition.surah;

    final startArabic = (startSurahNum >= 1 && startSurahNum <= 114)
        ? quranSurahs[startSurahNum - 1].arabicName
        : null;

    final endArabic = (endSurahNum >= 1 && endSurahNum <= 114)
        ? quranSurahs[endSurahNum - 1].arabicName
        : null;

    if (startArabic != null && endArabic != null && startArabic != endArabic) {
      return "$startArabic - $endArabic";
    }

    return startArabic ?? endArabic ?? "";
  }

  String get formattedVerseRange {
    final startSurahName = startPosition.surahNameId.isNotEmpty
        ? startPosition.surahNameId
        : (startPosition.surah >= 1 && startPosition.surah <= 114
              ? quranSurahs[startPosition.surah - 1].name
              : 'Al-Fatihah');

    final endSurahName = endPosition.surahNameId.isNotEmpty
        ? endPosition.surahNameId
        : (endPosition.surah >= 1 && endPosition.surah <= 114
              ? quranSurahs[endPosition.surah - 1].name
              : startSurahName);

    final startVerse = startPosition.verse > 0 ? startPosition.verse : 1;
    final endVerse = endPosition.verse > 0 ? endPosition.verse : 1;

    final isSameSurah =
        startPosition.surah == endPosition.surah ||
        startSurahName == endSurahName;

    if (isSameSurah) {
      return '$startSurahName $startVerse → $endVerse';
    } else {
      return '$startSurahName $startVerse → $endSurahName $endVerse';
    }
  }

  /// Posisi ayat terakhir yang sempat dibaca pada hari ini (untuk meta timeline).
  ///
  /// Menampilkan surah + ayat dari [lastReadPosition], mis. "Al-Baqarah 103".
  /// `null` bila hari ini belum punya sesi baca.
  String? get formattedLastReadPosition {
    final last = lastReadPosition;
    if (last == null || last.verse <= 0) return null;

    final surahName = last.surahNameId.isNotEmpty
        ? last.surahNameId
        : (last.surah >= 1 && last.surah <= 114
              ? quranSurahs[last.surah - 1].name
              : null);

    if (surahName == null) return null;
    return '$surahName ${last.verse}';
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

    // Satu-satunya tempat menit/jam diturunkan lokal, dan alasannya spesifik:
    // ini pembaruan **optimistis** — sesi baru baru saja selesai dibaca dan
    // server belum sempat mengirim `sessionSummary` yang diperbarui. Bila
    // menitnya dibiarkan menunjuk nilai lama, sesi pertama akan tampil "0
    // menit" sampai refresh, yang terasa seperti bug.
    //
    // Nilainya digantikan angka server begitu `sessionSummary` baru tiba
    // (`applyScheduleCompleted`/refresh), jadi tidak pernah menjadi sumber
    // kebenaran permanen. Di semua jalur lain — total harian, rekap, arsip,
    // analitik — menit dibaca langsung dari server.
    final newDurationSeconds =
        (prevSummary?.totalDuration.seconds ??
            sessions.fold<int>(0, (sum, s) => sum + s.duration.seconds)) +
        session.duration.seconds;
    final newMinutes = (newDurationSeconds / 60).round();

    final updatedSummary = SessionSummary(
      sessionCount: newCount,
      totalDuration: ReadingDuration(
        seconds: newDurationSeconds,
        minutes: newMinutes,
        hours: double.parse((newMinutes / 60).toStringAsFixed(1)),
      ),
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
      totalDuration: sessionSummary?.totalDuration ?? ReadingDuration.zero,
      lastReadPosition: endPosition,
    );

    return copyWith(
      status: result.status,
      sessionSummary: () => updatedSummary,
      reflection: result.reflection ?? reflection,
    );
  }
}
