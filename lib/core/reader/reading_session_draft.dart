import 'package:equatable/equatable.dart';

import '../../features/quran/domain/entities/position.dart';

/// Jenis sesi baca yang di-persist untuk recovery. Menentukan field mana yang
/// dipakai saat restore.
enum ReadingSessionKind {
  /// Mushaf fisik (`PhysicalTimerShell`): durasi dihitung wall-clock lewat
  /// `startedAtMillis` + `accumulatedSeconds`.
  physical,

  /// Reader digital (`QfVerseReaderShell`): durasi counter `durationSeconds` +
  /// posisi ayat berjalan (`startPosition`/`currentPosition`/`progressFraction`).
  appReader,
}

/// Satu bentuk persist bersama untuk recovery sesi baca — dipakai mushaf fisik
/// (`ReadingSessionKind.physical`) dan reader digital
/// (`ReadingSessionKind.appReader`, khatam personal + grup).
///
/// `durationSeconds` adalah sumber kebenaran durasi. Physical timer juga
/// menyimpan `startedAtMillis` + `accumulatedSeconds` supaya tetap akurat walau
/// app mati lama (wall-clock); app reader cukup memakai `durationSeconds`
/// (counter) + posisi.
class ReadingSessionDraft extends Equatable {
  final ReadingSessionKind kind;

  /// Identitas sesi: `scheduleId` (personal) atau `groupId:slotId` (grup).
  final String key;

  /// Sumber kebenaran durasi (detik).
  final int durationSeconds;

  final bool isFocusMode;

  /// Status play/pause saat di-persist (relevan untuk mushaf fisik; app reader
  /// timer-nya berjalan terus sehingga nilai ini selalu `true`).
  final bool isPlaying;

  // ── App reader ─────────────────────────────────────────────
  final Position? startPosition;
  final Position? currentPosition;
  final double? progressFraction;

  // ── Physical timer ─────────────────────────────────────────
  final int? startedAtMillis;
  final int? accumulatedSeconds;
  final String? targetTitle;
  final int? endSurah;
  final int? endVerse;
  final int? endPage;

  const ReadingSessionDraft({
    required this.kind,
    required this.key,
    this.durationSeconds = 0,
    this.isFocusMode = false,
    this.isPlaying = true,
    this.startPosition,
    this.currentPosition,
    this.progressFraction,
    this.startedAtMillis,
    this.accumulatedSeconds,
    this.targetTitle,
    this.endSurah,
    this.endVerse,
    this.endPage,
  });

  ReadingSessionDraft copyWith({
    ReadingSessionKind? kind,
    String? key,
    int? durationSeconds,
    bool? isFocusMode,
    bool? isPlaying,
    Position? startPosition,
    Position? currentPosition,
    double? progressFraction,
    int? startedAtMillis,
    int? accumulatedSeconds,
    String? targetTitle,
    int? endSurah,
    int? endVerse,
    int? endPage,
  }) {
    return ReadingSessionDraft(
      kind: kind ?? this.kind,
      key: key ?? this.key,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isFocusMode: isFocusMode ?? this.isFocusMode,
      isPlaying: isPlaying ?? this.isPlaying,
      startPosition: startPosition ?? this.startPosition,
      currentPosition: currentPosition ?? this.currentPosition,
      progressFraction: progressFraction ?? this.progressFraction,
      startedAtMillis: startedAtMillis ?? this.startedAtMillis,
      accumulatedSeconds: accumulatedSeconds ?? this.accumulatedSeconds,
      targetTitle: targetTitle ?? this.targetTitle,
      endSurah: endSurah ?? this.endSurah,
      endVerse: endVerse ?? this.endVerse,
      endPage: endPage ?? this.endPage,
    );
  }

  /// Durasi total untuk sesi physical (wall-clock). Untuk app reader, gunakan
  /// [durationSeconds] langsung.
  int computeElapsedSeconds() {
    if (!isPlaying || startedAtMillis == null || startedAtMillis == 0) {
      return accumulatedSeconds ?? durationSeconds;
    }
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final liveDelta = ((nowMillis - startedAtMillis!) / 1000).floor();
    return (accumulatedSeconds ?? 0) + (liveDelta > 0 ? liveDelta : 0);
  }

  @override
  List<Object?> get props => [
    kind,
    key,
    durationSeconds,
    isFocusMode,
    isPlaying,
    startPosition,
    currentPosition,
    progressFraction,
    startedAtMillis,
    accumulatedSeconds,
    targetTitle,
    endSurah,
    endVerse,
    endPage,
  ];
}
