import 'package:equatable/equatable.dart';

import 'player_repeat_mode.dart';

/// Preferensi pemutaran yang bertahan di perangkat.
///
/// Timer tidur sengaja tidak termasuk: ia berjalan untuk sesi mendengarkan
/// saat ini, bukan pilihan yang harus hidup setelah app dibuka lagi.
class MediaSettings extends Equatable {
  /// Pilihan kecepatan yang sah. Nilai tersimpan di luar daftar ini dianggap
  /// rusak dan jatuh ke [defaultSpeed].
  static const List<double> speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
  static const double defaultSpeed = 1.0;

  final PlayerRepeatMode repeatMode;
  final double speed;
  final bool autoNext;
  final bool backgroundAudioEnabled;
  final double quranVolume;
  final double ambientVolume;

  const MediaSettings({
    this.repeatMode = PlayerRepeatMode.all,
    this.speed = defaultSpeed,
    this.autoNext = true,
    this.backgroundAudioEnabled = false,
    this.quranVolume = 1.0,
    this.ambientVolume = 0.6,
  });

  MediaSettings copyWith({
    PlayerRepeatMode? repeatMode,
    double? speed,
    bool? autoNext,
    bool? backgroundAudioEnabled,
    double? quranVolume,
    double? ambientVolume,
  }) {
    return MediaSettings(
      repeatMode: repeatMode ?? this.repeatMode,
      speed: speed ?? this.speed,
      autoNext: autoNext ?? this.autoNext,
      backgroundAudioEnabled:
          backgroundAudioEnabled ?? this.backgroundAudioEnabled,
      quranVolume: quranVolume ?? this.quranVolume,
      ambientVolume: ambientVolume ?? this.ambientVolume,
    );
  }

  @override
  List<Object?> get props => [
    repeatMode,
    speed,
    autoNext,
    backgroundAudioEnabled,
    quranVolume,
    ambientVolume,
  ];
}
