import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:video_player/video_player.dart';

/// Kelas dasar layanan pemutar video.
///
/// Satu controller dimiliki service, bukan widget, sehingga widget tinggal
/// merender controller yang sudah diinisialisasi.
abstract class BaseVideoPlayerService {
  VideoPlayerController? _controller;

  VideoPlayerController? get controller => _controller;

  bool get isReady => _controller?.value.isInitialized ?? false;

  @protected
  set controller(VideoPlayerController? value) {
    _controller = value;
  }

  Future<bool> play() async {
    final current = _controller;
    if (current == null || !current.value.isInitialized) return false;
    try {
      await current.play();
      return true;
    } catch (error) {
      debugPrint('Video gagal diputar: $error');
      return false;
    }
  }

  Future<void> pause() async {
    final current = _controller;
    if (current != null && current.value.isInitialized) await current.pause();
  }

  Future<void> setVolume(double volume) async {
    final current = _controller;
    if (current != null && current.value.isInitialized) {
      await current.setVolume(volume.clamp(0.0, 1.0).toDouble());
    }
  }

  @mustCallSuper
  @disposeMethod
  Future<void> dispose() async {
    await disposeController();
  }

  @protected
  Future<void> disposeController() async {
    await _controller?.dispose();
    _controller = null;
  }
}
