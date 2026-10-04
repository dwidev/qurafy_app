import 'package:equatable/equatable.dart';

enum WeeklyDayStatus { completed, paused, missed, today, upcoming }

WeeklyDayStatus weeklyDayStatusFromJson(String? value) {
  return switch (value) {
    'completed' => WeeklyDayStatus.completed,
    'paused' => WeeklyDayStatus.paused,
    'today' => WeeklyDayStatus.today,
    'upcoming' => WeeklyDayStatus.upcoming,
    _ => WeeklyDayStatus.missed,
  };
}

/// Position of a reading boundary for weekly recap.
/// BE note (UI-only for now): expose `surahName` (Indonesia) + `surahNameAr`
/// per position so banner/detail can render both without extra lookup.
/// Shape proposal for BE: `startPosition`/`endPosition` same as `ReadingPosition`
/// plus `surahNameAr`.
class WeeklyRecapPosition extends Equatable {
  final int? page;
  final int? surah;
  final int? verse;
  final int? juz;
  final String? surahName;
  final String? surahNameAr;

  const WeeklyRecapPosition({
    this.page,
    this.surah,
    this.verse,
    this.juz,
    this.surahName,
    this.surahNameAr,
  });

  @override
  List<Object?> get props => [page, surah, verse, juz, surahName, surahNameAr];
}

/// Reflection note attached to a day's schedule.
/// BE note: weekly recap returns per-day `reflection` when available:
/// `{ feelingEmoji, feelingLabel, encryptedContent, encryptionIv }` — lihat
/// `docs/api-contract.md` §8.3. `feelingEmoji`/`feelingLabel` adalah mood
/// plaintext; badan note E2E-encrypted, jadi klien mendekripsinya di
/// [GetWeeklyRecapUseCase] dan mengisi [note].
class WeeklyDayReflection extends Equatable {
  final String feelingEmoji;
  final String feelingLabel;
  final String? notePreview;
  final String? encryptedContent;
  final String? encryptionIv;

  /// Hasil dekripsi lokal dari [encryptedContent] + [encryptionIv].
  /// Diisi di use case (bukan UI); null bila tidak ada body atau gagal.
  final String? note;

  const WeeklyDayReflection({
    required this.feelingEmoji,
    required this.feelingLabel,
    this.notePreview,
    this.encryptedContent,
    this.encryptionIv,
    this.note,
  });

  bool get hasNote => note != null && note!.trim().isNotEmpty;

  WeeklyDayReflection copyWith({String? note}) {
    return WeeklyDayReflection(
      feelingEmoji: feelingEmoji,
      feelingLabel: feelingLabel,
      notePreview: notePreview,
      encryptedContent: encryptedContent,
      encryptionIv: encryptionIv,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
    feelingEmoji,
    feelingLabel,
    notePreview,
    encryptedContent,
    encryptionIv,
    note,
  ];
}

String _verseRangeLabel(WeeklyRecapPosition? start, WeeklyRecapPosition? end) {
  final startName = start?.surahName;
  final endName = end?.surahName;
  final startVerse = start?.verse;
  final endVerse = end?.verse;
  if (startName == null || endName == null) return '';
  if (startName == endName && startVerse != null && endVerse != null) {
    return '$startName $startVerse → $endVerse';
  }
  if (startVerse != null && endVerse != null) {
    return '$startName $startVerse → $endName $endVerse';
  }
  return '$startName → $endName';
}

/// One reading session inside a day of the weekly recap.
/// BE note: optional per-day `sessions[]` in `dailyBreakdown` —
/// `{ startedAt, endedAt, durationSeconds, startPosition, endPosition }`.
/// `sessionNumber` is auto-assigned by index (1-based) when rendering.
class WeeklyDaySession extends Equatable {
  final String startedAt;
  final String endedAt;
  final int durationSeconds;
  final WeeklyRecapPosition? startPosition;
  final WeeklyRecapPosition? endPosition;

  const WeeklyDaySession({
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.startPosition,
    this.endPosition,
  });

  int get durationMinutes => (durationSeconds / 60).ceil();

  /// Formats `HH:mm – HH:mm`; accepts raw `HH:mm` or ISO timestamps.
  String get timeRange {
    String fmt(String raw) {
      if (raw.isEmpty) return '';
      final dt = DateTime.tryParse(raw);
      if (dt == null) return raw;
      final local = dt.toLocal();
      return '${local.hour.toString().padLeft(2, '0')}'
          ':${local.minute.toString().padLeft(2, '0')}';
    }

    final start = fmt(startedAt);
    final end = fmt(endedAt);
    if (start.isEmpty && end.isEmpty) return '';
    return '$start – $end';
  }

  String get positionLabel => _verseRangeLabel(startPosition, endPosition);

  @override
  List<Object?> get props => [
    startedAt,
    endedAt,
    durationSeconds,
    startPosition,
    endPosition,
  ];
}

class WeeklyDayBreakdown extends Equatable {
  final String date;
  final String dayName;
  final WeeklyDayStatus status;
  final int durationMinutes;
  final int pagesRead;
  final bool isTargetMet;

  /// Kontrak §8.3 — flat label per hari (omitempty, fallback bila position null).
  final String? planName;
  final String? surahNameId;
  final String? surahNameArabic;

  /// Rentang sesi aktual hari itu (sesi paling awal → paling akhir).
  final WeeklyRecapPosition? startPosition;
  final WeeklyRecapPosition? endPosition;
  final WeeklyDayReflection? reflection;
  final List<WeeklyDaySession> sessions;

  const WeeklyDayBreakdown({
    required this.date,
    required this.dayName,
    required this.status,
    required this.durationMinutes,
    required this.pagesRead,
    required this.isTargetMet,
    this.planName,
    this.surahNameId,
    this.surahNameArabic,
    this.startPosition,
    this.endPosition,
    this.reflection,
    this.sessions = const [],
  });

  bool get hasReflection => reflection != null;

  bool get hasSessions => sessions.isNotEmpty;

  bool get shouldShowSessions => sessions.length > 1;

  WeeklyDayBreakdown copyWith({WeeklyDayReflection? reflection}) {
    return WeeklyDayBreakdown(
      date: date,
      dayName: dayName,
      status: status,
      durationMinutes: durationMinutes,
      pagesRead: pagesRead,
      isTargetMet: isTargetMet,
      planName: planName,
      surahNameId: surahNameId,
      surahNameArabic: surahNameArabic,
      startPosition: startPosition,
      endPosition: endPosition,
      reflection: reflection ?? this.reflection,
      sessions: sessions,
    );
  }

  String get formattedVerseRange {
    final label = _verseRangeLabel(startPosition, endPosition);
    if (label.isNotEmpty) return label;
    if (surahNameId != null && surahNameId!.trim().isNotEmpty) {
      return surahNameId!;
    }
    return '';
  }

  String get formattedArabicRange {
    final startAr = startPosition?.surahNameAr;
    final endAr = endPosition?.surahNameAr;
    if (startAr != null && endAr != null) {
      if (startAr == endAr) return startAr;
      return '$startAr → $endAr';
    }
    if (surahNameArabic != null && surahNameArabic!.trim().isNotEmpty) {
      return surahNameArabic!;
    }
    return '';
  }

  @override
  List<Object?> get props => [
    date,
    dayName,
    status,
    durationMinutes,
    pagesRead,
    isTargetMet,
    startPosition,
    endPosition,
    reflection,
    sessions,
  ];
}

class WeeklyRecap extends Equatable {
  final String weekStart;
  final String weekEnd;
  final String weekLabel;
  final bool isEmpty;
  final int totalDurationMinutes;
  final int totalPagesRead;
  final int activeDays;
  final int targetMetDays;
  final int missedDays;
  final int pausedDays;
  final List<WeeklyDayBreakdown> dailyBreakdown;

  /// UI-only enrichment (nullable for backward compat).
  /// BE proposal: top-level `plan: { id, name }` so banner can show plan title
  /// without extra fetch. Falls back to null when backend not yet sends it.
  final String? planId;
  final String? planName;

  const WeeklyRecap({
    required this.weekStart,
    required this.weekEnd,
    required this.weekLabel,
    required this.isEmpty,
    required this.totalDurationMinutes,
    required this.totalPagesRead,
    required this.activeDays,
    required this.targetMetDays,
    required this.missedDays,
    required this.pausedDays,
    required this.dailyBreakdown,
    this.planId,
    this.planName,
  });

  int get reflectionsCount =>
      dailyBreakdown.where((d) => d.hasReflection).length;

  WeeklyRecap copyWith({List<WeeklyDayBreakdown>? dailyBreakdown}) {
    return WeeklyRecap(
      weekStart: weekStart,
      weekEnd: weekEnd,
      weekLabel: weekLabel,
      isEmpty: isEmpty,
      totalDurationMinutes: totalDurationMinutes,
      totalPagesRead: totalPagesRead,
      activeDays: activeDays,
      targetMetDays: targetMetDays,
      missedDays: missedDays,
      pausedDays: pausedDays,
      dailyBreakdown: dailyBreakdown ?? this.dailyBreakdown,
      planId: planId,
      planName: planName,
    );
  }

  WeeklyRecapPosition? get weekStartPosition {
    for (final d in dailyBreakdown) {
      if (d.startPosition != null) return d.startPosition;
    }
    return null;
  }

  WeeklyRecapPosition? get weekEndPosition {
    for (final d in dailyBreakdown.reversed) {
      if (d.endPosition != null) return d.endPosition;
    }
    return null;
  }

  String get weekSurahRangeLabel {
    final start = weekStartPosition?.surahName;
    final end = weekEndPosition?.surahName;
    if (start == null || end == null) return '';
    if (start == end) return start;
    return '$start → $end';
  }

  String get weekSurahRangeLabelAr {
    final start = weekStartPosition?.surahNameAr;
    final end = weekEndPosition?.surahNameAr;
    if (start == null || end == null) return '';
    if (start == end) return start;
    return '$start → $end';
  }

  @override
  List<Object?> get props => [
    weekStart,
    weekEnd,
    weekLabel,
    isEmpty,
    totalDurationMinutes,
    totalPagesRead,
    activeDays,
    targetMetDays,
    missedDays,
    pausedDays,
    dailyBreakdown,
    planId,
    planName,
  ];
}
