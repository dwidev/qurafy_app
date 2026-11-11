import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

/// Pemutar khusus suara latar, terpisah dari pemutar murottal.
///
/// Satu klip diputar berulang tanpa jeda dan volumenya mengikuti pilihan
/// pengguna. Kegagalan jaringan diabaikan diam-diam: murottal tetap jalan dan
/// video latar tetap tampil.
@lazySingleton
class AmbientAudioService {
  final AudioPlayer _player = AudioPlayer();
  String? _currentUrl;

  /// Memutar [url] berulang. Bila URL sama dengan yang sedang aktif, hanya
  /// volumenya yang diperbarui agar audio tidak terputus.
  Future<void> play({required String url, required double volume}) async {
    if (_currentUrl == url) {
      await setVolume(volume);
      if (!_player.playing) await _player.play();
      return;
    }

    _currentUrl = url;
    try {
      await _player.setUrl(url);
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(volume);
      await _player.play();
    } catch (error) {
      debugPrint('Suara latar gagal dimuat: $error');
    }
  }

  Future<void> setVolume(double volume) async {
    try {
      await _player.setVolume(volume.clamp(0.0, 1.0).toDouble());
    } catch (error) {
      debugPrint('Volume suara latar gagal diubah: $error');
    }
  }

  Future<void> stop() async {
    _currentUrl = null;
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('Suara latar gagal dihentikan: $error');
    }
  }

  @disposeMethod
  void dispose() {
    _player.dispose();
  }
}
