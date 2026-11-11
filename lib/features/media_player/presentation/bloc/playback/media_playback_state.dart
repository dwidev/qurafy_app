import 'package:equatable/equatable.dart';
import 'package:video_player/video_player.dart';

import '../../../domain/entities/ambient_sound.dart';
import '../../../domain/entities/player_track.dart';

enum MediaPlaybackStatus { idle, loading, ready, error }

/// State audio + video pemutar murottal.
class MediaPlaybackState extends Equatable {
  final MediaPlaybackStatus status;
  final String? errorMessage;
  final PlayerTrack? currentTrack;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;

  /// Volume murottal (0.0–1.0), terpisah dari volume suara latar.
  final double quranVolume;

  /// Suara latar yang aktif; [AmbientSound.none] berarti hanya murottal.
  final AmbientSound ambient;
  final double ambientVolume;

  /// `true` selama audio/video suara latar sedang dimuat.
  final bool isAmbientLoading;

  /// Controller video ambient dari service. Dirender begitu initialized.
  final VideoPlayerController? ambientVideoController;

  const MediaPlaybackState({
    this.status = MediaPlaybackStatus.idle,
    this.errorMessage,
    this.currentTrack,
    this.currentIndex = 0,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.quranVolume = 1.0,
    this.ambient = AmbientSound.none,
    this.ambientVolume = 0.6,
    this.isAmbientLoading = false,
    this.ambientVideoController,
  });

  Duration get duration => currentTrack?.duration ?? Duration.zero;

  MediaPlaybackState copyWith({
    MediaPlaybackStatus? status,
    String? errorMessage,
    PlayerTrack? Function()? currentTrack,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    double? quranVolume,
    AmbientSound? ambient,
    double? ambientVolume,
    bool? isAmbientLoading,
    VideoPlayerController? Function()? ambientVideoController,
  }) {
    return MediaPlaybackState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      currentTrack: currentTrack != null ? currentTrack() : this.currentTrack,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      quranVolume: quranVolume ?? this.quranVolume,
      ambient: ambient ?? this.ambient,
      ambientVolume: ambientVolume ?? this.ambientVolume,
      isAmbientLoading: isAmbientLoading ?? this.isAmbientLoading,
      ambientVideoController: ambientVideoController != null
          ? ambientVideoController()
          : this.ambientVideoController,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    currentTrack,
    currentIndex,
    isPlaying,
    position,
    quranVolume,
    ambient,
    ambientVolume,
    isAmbientLoading,
    ambientVideoController,
  ];
}
