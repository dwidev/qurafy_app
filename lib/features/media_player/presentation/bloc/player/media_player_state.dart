import 'package:equatable/equatable.dart';

import '../../../../quran/domain/entities/reciter.dart';
import '../../../../quran/domain/entities/surah.dart';
import '../../../domain/entities/ambient_sound.dart';
import '../../../domain/entities/player_track.dart';

enum MediaPlayerStatus { loading, ready, error }

/// Mode pengulangan yang ditawarkan lembar pengaturan pemutar.
enum PlayerRepeatMode { off, all, one }

class MediaPlayerState extends Equatable {
  final MediaPlayerStatus status;
  final String? errorMessage;
  final List<Reciter> reciters;
  final List<PlayerTrack> queue;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;
  final PlayerRepeatMode repeatMode;
  final double speed;
  final bool autoNext;

  /// Suara latar yang aktif; [AmbientSound.none] berarti hanya murottal.
  final AmbientSound ambient;
  final double ambientVolume;

  /// `null` berarti timer tidur tidak aktif.
  final int? sleepTimerMinutes;

  const MediaPlayerState({
    this.status = MediaPlayerStatus.loading,
    this.errorMessage,
    this.reciters = const [],
    this.queue = const [],
    this.currentIndex = 0,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.repeatMode = PlayerRepeatMode.all,
    this.speed = 1.0,
    this.autoNext = true,
    this.ambient = AmbientSound.none,
    this.ambientVolume = 0.6,
    this.sleepTimerMinutes,
  });

  PlayerTrack? get currentTrack {
    if (queue.isEmpty) return null;
    final index = currentIndex.clamp(0, queue.length - 1);
    return queue[index];
  }

  Surah? get currentSurah => currentTrack?.surah;

  Reciter? get currentReciter => currentTrack?.reciter;

  Duration get duration => currentTrack?.duration ?? Duration.zero;

  /// Empat track setelah track aktif, dipakai daftar "Berikutnya".
  List<PlayerTrack> get upNext {
    if (queue.isEmpty) return const [];
    final start = (currentIndex + 1).clamp(0, queue.length);
    return queue.skip(start).take(4).toList();
  }

  MediaPlayerState copyWith({
    MediaPlayerStatus? status,
    String? errorMessage,
    List<Reciter>? reciters,
    List<PlayerTrack>? queue,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    PlayerRepeatMode? repeatMode,
    double? speed,
    bool? autoNext,
    AmbientSound? ambient,
    double? ambientVolume,
    int? Function()? sleepTimerMinutes,
  }) {
    return MediaPlayerState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      reciters: reciters ?? this.reciters,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      repeatMode: repeatMode ?? this.repeatMode,
      speed: speed ?? this.speed,
      autoNext: autoNext ?? this.autoNext,
      ambient: ambient ?? this.ambient,
      ambientVolume: ambientVolume ?? this.ambientVolume,
      sleepTimerMinutes: sleepTimerMinutes != null
          ? sleepTimerMinutes()
          : this.sleepTimerMinutes,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    reciters,
    queue,
    currentIndex,
    isPlaying,
    position,
    repeatMode,
    speed,
    autoNext,
    ambient,
    ambientVolume,
    sleepTimerMinutes,
  ];
}
