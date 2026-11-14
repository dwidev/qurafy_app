import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

/// Pemutar adzan penuh di dalam aplikasi.
///
/// Hanya dipakai saat aplikasi hidup: saat aplikasi di latar belakang atau
/// dimatikan, bunyi diputar oleh layanan notifikasi sistem, bukan oleh kelas
/// ini. Sesi audio memakai mode ucapan sehingga musik aplikasi lain dikecilkan,
/// bukan dihentikan.
@lazySingleton
class AdhanAudioService {
  /// Berkas Flutter asset; harus ada agar in-app playback berbunyi.
  static const String fullAdhanAsset = 'assets/audio/adhan/adhan_full.m4a';

  final AudioPlayer _player = AudioPlayer();
  bool? _assetAvailable;

  /// Apakah berkas adzan ikut dibundel di build ini.
  Future<bool> isAvailable() async {
    final cached = _assetAvailable;
    if (cached != null) return cached;

    try {
      await rootBundle.load(fullAdhanAsset);
      _assetAvailable = true;
    } catch (error) {
      debugPrint('[AdhanAudio] aset belum tersedia: $error');
      _assetAvailable = false;
    }
    return _assetAvailable!;
  }

  /// Memutar adzan penuh dan menunggu sampai selesai, dihentikan, atau gagal.
  Future<bool> play() async {
    if (!await isAvailable()) return false;

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
      await _player.setAsset(fullAdhanAsset);
      debugPrint('[AdhanAudio] mulai memutar $fullAdhanAsset');
      await _player.play();
      debugPrint('[AdhanAudio] pemutaran selesai/dihentikan');
      return true;
    } catch (error) {
      debugPrint('[AdhanAudio] gagal memutar adzan: $error');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('[AdhanAudio] gagal menghentikan adzan: $error');
    }
  }

  @disposeMethod
  void dispose() {
    _player.dispose();
  }
}
