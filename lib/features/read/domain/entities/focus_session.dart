import 'package:equatable/equatable.dart';

class FocusSession extends Equatable {
  final String scheduleId;
  final int startedAtMillis;
  final int accumulatedSeconds;
  final bool isPlaying;
  final bool isFocusMode;
  final String? targetTitle;
  final int? endSurah;
  final int? endVerse;
  final int? endPage;

  const FocusSession({
    required this.scheduleId,
    required this.startedAtMillis,
    this.accumulatedSeconds = 0,
    this.isPlaying = true,
    this.isFocusMode = false,
    this.targetTitle,
    this.endSurah,
    this.endVerse,
    this.endPage,
  });

  FocusSession copyWith({
    String? scheduleId,
    int? startedAtMillis,
    int? accumulatedSeconds,
    bool? isPlaying,
    bool? isFocusMode,
    String? targetTitle,
    int? endSurah,
    int? endVerse,
    int? endPage,
  }) {
    return FocusSession(
      scheduleId: scheduleId ?? this.scheduleId,
      startedAtMillis: startedAtMillis ?? this.startedAtMillis,
      accumulatedSeconds: accumulatedSeconds ?? this.accumulatedSeconds,
      isPlaying: isPlaying ?? this.isPlaying,
      isFocusMode: isFocusMode ?? this.isFocusMode,
      targetTitle: targetTitle ?? this.targetTitle,
      endSurah: endSurah ?? this.endSurah,
      endVerse: endVerse ?? this.endVerse,
      endPage: endPage ?? this.endPage,
    );
  }

  int computeElapsedSeconds() {
    if (!isPlaying || startedAtMillis == 0) {
      return accumulatedSeconds;
    }
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final liveDelta = ((nowMillis - startedAtMillis) / 1000).floor();
    return accumulatedSeconds + (liveDelta > 0 ? liveDelta : 0);
  }

  @override
  List<Object?> get props => [
        scheduleId,
        startedAtMillis,
        accumulatedSeconds,
        isPlaying,
        isFocusMode,
        targetTitle,
        endSurah,
        endVerse,
        endPage,
      ];
}
