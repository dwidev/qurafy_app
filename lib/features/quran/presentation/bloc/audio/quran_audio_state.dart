import 'package:equatable/equatable.dart';

import '../../../domain/entities/verse.dart';

class QuranAudioState extends Equatable {
  final bool isPlaying;
  final bool isBuffering;
  final bool isCompleted;
  final Verse? activeVerse;
  final int? activeWordPosition;
  final Duration position;
  final Duration duration;
  final List<Verse> playlist;

  const QuranAudioState({
    this.isPlaying = false,
    this.isBuffering = false,
    this.isCompleted = false,
    this.activeVerse,
    this.activeWordPosition,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.playlist = const [],
  });

  bool get hasActiveAudio => activeVerse != null;

  QuranAudioState copyWith({
    bool? isPlaying,
    bool? isBuffering,
    bool? isCompleted,
    Verse? Function()? activeVerse,
    int? Function()? activeWordPosition,
    Duration? position,
    Duration? duration,
    List<Verse>? playlist,
  }) {
    return QuranAudioState(
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      isCompleted: isCompleted ?? this.isCompleted,
      activeVerse: activeVerse != null ? activeVerse() : this.activeVerse,
      activeWordPosition: activeWordPosition != null
          ? activeWordPosition()
          : this.activeWordPosition,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      playlist: playlist ?? this.playlist,
    );
  }

  @override
  List<Object?> get props => [
    isPlaying,
    isBuffering,
    isCompleted,
    activeVerse,
    activeWordPosition,
    position,
    duration,
    playlist,
  ];
}
