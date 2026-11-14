import '../../domain/entities/media_settings.dart';
import '../../domain/entities/player_repeat_mode.dart';

/// Pemetaan [MediaSettings] ke satu JSON di perangkat.
///
/// Nilai yang rusak atau tidak dikenal jatuh ke bawaan; preferensi pemutar
/// tidak boleh membuat audio gagal jalan karena data lama.
abstract final class MediaSettingsModel {
  static MediaSettings fromJson(Map<String, dynamic> json) {
    return MediaSettings(
      repeatMode: _repeatMode(json['repeatMode']),
      speed: _speed(json['speed']),
      autoNext: _bool(json['autoNext'], fallback: true),
      backgroundAudioEnabled: _bool(
        json['backgroundAudioEnabled'],
        fallback: false,
      ),
      quranVolume: _volume(json['quranVolume'], fallback: 1.0),
      ambientVolume: _volume(json['ambientVolume'], fallback: 0.6),
    );
  }

  static Map<String, dynamic> toJson(MediaSettings settings) {
    return {
      'repeatMode': settings.repeatMode.name,
      'speed': settings.speed,
      'autoNext': settings.autoNext,
      'backgroundAudioEnabled': settings.backgroundAudioEnabled,
      'quranVolume': settings.quranVolume,
      'ambientVolume': settings.ambientVolume,
    };
  }

  static PlayerRepeatMode _repeatMode(Object? raw) {
    for (final mode in PlayerRepeatMode.values) {
      if (mode.name == raw) return mode;
    }
    return const MediaSettings().repeatMode;
  }

  static double _speed(Object? raw) {
    final speed = raw is num ? raw.toDouble() : null;
    return MediaSettings.speeds.contains(speed)
        ? speed!
        : MediaSettings.defaultSpeed;
  }

  static bool _bool(Object? raw, {required bool fallback}) {
    return raw is bool ? raw : fallback;
  }

  static double _volume(Object? raw, {required double fallback}) {
    if (raw is! num) return fallback;
    final volume = raw.toDouble();
    if (volume.isNaN || volume.isInfinite) return fallback;
    return volume.clamp(0.0, 1.0).toDouble();
  }
}
