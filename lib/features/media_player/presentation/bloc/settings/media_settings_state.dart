import 'package:equatable/equatable.dart';

import '../../../domain/entities/player_repeat_mode.dart';

/// Preferensi pemutaran yang bisa diubah pengguna.
class MediaSettingsState extends Equatable {
  final PlayerRepeatMode repeatMode;
  final double speed;
  final bool autoNext;

  /// Audio tetap diputar saat aplikasi di latar belakang. Hanya untuk Pro.
  final bool backgroundAudioEnabled;

  /// `null` berarti timer tidur tidak aktif.
  final int? sleepTimerMinutes;

  const MediaSettingsState({
    this.repeatMode = PlayerRepeatMode.all,
    this.speed = 1.0,
    this.autoNext = true,
    this.backgroundAudioEnabled = false,
    this.sleepTimerMinutes,
  });

  MediaSettingsState copyWith({
    PlayerRepeatMode? repeatMode,
    double? speed,
    bool? autoNext,
    bool? backgroundAudioEnabled,
    int? Function()? sleepTimerMinutes,
  }) {
    return MediaSettingsState(
      repeatMode: repeatMode ?? this.repeatMode,
      speed: speed ?? this.speed,
      autoNext: autoNext ?? this.autoNext,
      backgroundAudioEnabled:
          backgroundAudioEnabled ?? this.backgroundAudioEnabled,
      sleepTimerMinutes: sleepTimerMinutes != null
          ? sleepTimerMinutes()
          : this.sleepTimerMinutes,
    );
  }

  @override
  List<Object?> get props => [
    repeatMode,
    speed,
    autoNext,
    backgroundAudioEnabled,
    sleepTimerMinutes,
  ];
}
