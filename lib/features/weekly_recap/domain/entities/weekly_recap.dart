import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';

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
///
/// Memakai model `Position` seragam (`docs/api-contract.md` §3.1 dan §8.3):
/// keenam field (`page`, `surah`, `verse`, `juz`, `surahNameId`,
/// `surahNameArabic`) wajib hadir di wire. Objek `startPosition`/
/// `endPosition` secara keseluruhan boleh `null` bila tidak ada sesi
/// (lihat catatan §8.3), tetapi saat ada, field-field di dalamnya tidak
/// nullable.
typedef WeeklyRecapPosition = Position;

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
  if (start == null || end == null) return '';
  final startName = start.surahNameId;
  final endName = end.surahNameId;
  final startVerse = start.verse;
  final endVerse = end.verse;
  if (startName == endName) {
    return '$startName $startVerse → $endVerse';
  }
  return '$startName $startVerse → $endName $endVerse';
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

  /// Nomor hari jadwal ini di dalam plan-nya dan total hari plan itu
  /// (mis. "Hari 1 dari 30"). Keduanya ikut `omitempty` di wire — hanya
  /// muncul pada hari yang punya jadwal khatam (lihat §8.3), jadi hari tanpa
  /// jadwal bernilai `null`.
  final int? dayNumber;
  final int? totalDays;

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
    this.dayNumber,
    this.totalDays,
    this.startPosition,
    this.endPosition,
    this.reflection,
    this.sessions = const [],
  });

  bool get hasReflection => reflection != null;

  bool get hasSessions => sessions.isNotEmpty;

  bool get shouldShowSessions => sessions.length > 1;

  /// Label progres hari ("Hari 1 dari 30"), kosong bila salah satu bagian
  /// tidak dikirim server — hari tanpa jadwal memang tidak punya nomor hari.
  String get dayProgressLabel {
    final number = dayNumber;
    final total = totalDays;
    if (number == null || total == null) return '';
    return 'Hari $number dari $total';
  }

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
      dayNumber: dayNumber,
      totalDays: totalDays,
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
    final start = startPosition;
    final end = endPosition;
    if (start != null && end != null) {
      if (start.surahNameArabic == end.surahNameArabic) {
        return start.surahNameArabic;
      }
      return '${start.surahNameArabic} → ${end.surahNameArabic}';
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
    planName,
    surahNameId,
    surahNameArabic,
    dayNumber,
    totalDays,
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

  /// Nama plan yang menandai pekan itu (kontrak §8.3, `omitempty`).
  ///
  /// Plan dengan jumlah hari terbanyak di pekan tersebut; plan yang lebih tua
  /// menang bila jumlahnya sama. Dipakai memberi judul rekap (mis. "Rekap
  /// pekan ini: Khatam Ramadhan #1") tanpa fetch tambahan. `null` / kosong bila
  /// tidak ada jadwal sama sekali di pekan itu.
  ///
  /// [planId] dipertahankan untuk kompatibilitas parser lama, tetapi §8.3
  /// **tidak** lagi mengirim field itu — nilainya `null`.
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
    final start = weekStartPosition?.surahNameId;
    final end = weekEndPosition?.surahNameId;
    if (start == null || end == null) return '';
    if (start == end) return start;
    return '$start → $end';
  }

  String get weekSurahRangeLabelAr {
    final start = weekStartPosition?.surahNameArabic;
    final end = weekEndPosition?.surahNameArabic;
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
