import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

/// Kelas dasar layanan pemutar audio (audio player service).
///
/// Menyediakan instance [AudioPlayer] beserta getter stream state, posisi,
/// durasi, dan kendali dasar (play, pause, togglePlay, seek, stop, dispose).
abstract class BaseAudioPlayerService {
  final AudioPlayer player = AudioPlayer();

  Stream<PlayerState> get playerStateStream => player.playerStateStream;
  Stream<ProcessingState> get processingStateStream =>
      player.processingStateStream;
  Stream<Duration> get positionStream => player.positionStream;
  Stream<Duration> get bufferedPositionStream => player.bufferedPositionStream;
  Stream<Duration?> get durationStream => player.durationStream;
  Stream<int?> get currentIndexStream => player.currentIndexStream;
  Stream<double> get speedStream => player.speedStream;

  Future<void> play() => player.play();

  Future<void> pause() => player.pause();

  Future<void> togglePlay() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> seek(Duration position) => player.seek(position);

  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  Future<void> setVolume(double volume) =>
      player.setVolume(volume.clamp(0.0, 1.0).toDouble());

  Future<void> setLoopMode(LoopMode mode) => player.setLoopMode(mode);

  Future<void> stop() => player.stop();

  @mustCallSuper
  @disposeMethod
  void dispose() {
    player.dispose();
  }
}
