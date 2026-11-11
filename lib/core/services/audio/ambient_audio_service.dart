import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import 'base_audio_player_service.dart';

/// Pemutar khusus suara latar, terpisah dari pemutar murottal.
///
/// Satu klip diputar berulang tanpa jeda dan volumenya mengikuti pilihan
/// pengguna. Kegagalan jaringan diabaikan diam-diam: murottal tetap jalan dan
/// video latar tetap tampil.
@lazySingleton
class AmbientAudioService extends BaseAudioPlayerService {
  AudioPlayer get _player => player;
  String? _currentUrl;

  /// Menyiapkan [url] tanpa memulai pemutaran.
  ///
  /// Dipakai coordinator agar audio baru berbunyi setelah video juga siap.
  Future<bool> prepare({required String url, required double volume}) async {
    if (_currentUrl == url) {
      await setVolume(volume);
      return true;
    }

    _currentUrl = url;
    try {
      await _player.setUrl(url);
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(volume.clamp(0.0, 1.0).toDouble());
      return true;
    } catch (error) {
      debugPrint('Suara latar gagal dimuat: $error');
      _currentUrl = null;
      return false;
    }
  }

  /// Memulai klip yang sudah disiapkan [prepare].
  ///
  /// Tidak menunggu `play()` selesai: di `just_audio` future itu baru selesai
  /// ketika playback berhenti/pause, bukan saat audio mulai berbunyi.
  Future<bool> start() async {
    if (_currentUrl == null) return false;
    _player.play().catchError((Object error) {
      debugPrint('Suara latar gagal diputar: $error');
    });
    return true;
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      await _player.setVolume(volume.clamp(0.0, 1.0).toDouble());
    } catch (error) {
      debugPrint('Volume suara latar gagal diubah: $error');
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _player.pause();
    } catch (error) {
      debugPrint('Suara latar gagal dijeda: $error');
    }
  }

  /// Melanjutkan klip yang sedang aktif. `false` bila belum ada klip.
  Future<bool> resume() async {
    final url = _currentUrl;
    if (url == null) return false;
    if (!_player.playing) {
      _player.play().catchError((Object error) {
        debugPrint('Suara latar gagal dilanjutkan: $error');
      });
    }
    return true;
  }

  /// Menghentikan sementara tanpa membuang klip, sehingga memilih ulang suara
  /// yang sama tidak perlu mengunduh ulang.
  @override
  Future<void> stop() async {
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } catch (error) {
      debugPrint('Suara latar gagal dihentikan: $error');
    }
  }

  /// Menghentikan total dan membuang sumber. Dipakai saat halaman pemutar
  /// ditutup, supaya tidak ada audio yang tertinggal.
  Future<void> reset() async {
    _currentUrl = null;
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('Suara latar gagal di-reset: $error');
    }
  }

  @override
  @disposeMethod
  void dispose() {
    super.dispose();
  }
}
