import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:video_player/video_player.dart';

import '../audio/ambient_audio_service.dart';
import 'ambient_video_player_service.dart';

/// Satu pintu untuk suara latar: audio dan video dimuat bersamaan.
///
/// Video tetap tersedia untuk dirender begitu `initialize()` selesai — UI tidak
/// menunggu flag kesiapan audio. Loading baru selesai setelah keduanya
/// benar-benar siap dijalankan.
@lazySingleton
class AmbientMediaService extends ChangeNotifier {
  final AmbientAudioService _audio;
  final AmbientVideoPlayerService _video;

  bool _isReady = false;
  bool _isLoading = false;
  bool _exposeController = false;
  bool _shouldPlay = false;
  int _generation = 0;

  /// Rantai antrean agar dua request ambient tidak saling menimpa.
  Future<void> _pending = Future<void>.value();

  AmbientMediaService(this._audio, this._video);

  bool get isReady => _isReady;

  bool get isLoading => _isLoading;

  /// Controller yang boleh dirender UI. `null` selama transisi/berhenti.
  VideoPlayerController? get videoController =>
      _exposeController ? _video.controller : null;

  Future<void> play({
    String? audioUrl,
    String? videoUrl,
    required double volume,
  }) {
    final generation = ++_generation;
    _shouldPlay = true;
    _setReady(false);
    _setLoading(true);
    _exposeController = false;
    notifyListeners();

    final task = _pending.then(
      (_) => _play(generation, audioUrl, videoUrl, volume),
    );
    _pending = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  Future<void> _play(
    int generation,
    String? audioUrl,
    String? videoUrl,
    double volume,
  ) async {
    if (!_active(generation)) return;

    if (audioUrl == null || videoUrl == null) {
      await _stopPlayback();
      if (_active(generation)) _setLoading(false);
      return;
    }

    var audioPrepared = false;
    var videoPrepared = false;
    await Future.wait([
      _audio.prepare(url: audioUrl, volume: volume).then((ok) {
        audioPrepared = ok;
      }),
      _video.prepare(videoUrl).then((ok) {
        videoPrepared = ok;
      }),
    ]);
    if (!_active(generation)) return;

    if (!audioPrepared || !videoPrepared) {
      _setLoading(false);
      await _stopPlayback();
      return;
    }

    // Umbar controller sebelum audio start. Widget langsung merender video
    // (bukan menunggu audio), sama seperti pemutar video biasa.
    _exposeController = true;
    notifyListeners();
    await WidgetsBinding.instance.endOfFrame.timeout(
      const Duration(milliseconds: 300),
      onTimeout: () {},
    );
    if (!_active(generation)) return;

    final videoStarted = await _video.play();
    if (!_active(generation)) {
      await _stopPlayback();
      return;
    }

    final audioStarted = await _audio.start();
    if (!_active(generation)) {
      await _stopPlayback();
      return;
    }

    if (videoStarted && audioStarted) {
      _setReadyAndStopLoading();
      return;
    }
    _setLoading(false);
    await _stopPlayback();
  }

  bool _active(int generation) {
    final isValid = generation == _generation;
    return isValid && _shouldPlay;
  }

  Future<void> setVolume(double volume) => _audio.setVolume(volume);

  Future<void> pause() async {
    await Future.wait([_audio.pause(), _video.pause()]);
  }

  Future<void> resume() async {
    await Future.wait([_audio.resume(), _video.play()]);
  }

  Future<void> stop() async {
    _generation++;
    _shouldPlay = false;
    _setReady(false);
    _setLoading(false);
    _exposeController = false;
    notifyListeners();
    await _stopPlayback();
  }

  /// Hentikan total saat halaman pemutar ditutup. Sumber audio dibuang, jadi
  /// tidak mungkin ada sisa suara yang jalan di latar.
  Future<void> release() async {
    _generation++;
    _shouldPlay = false;
    _setReady(false);
    _setLoading(false);
    _exposeController = false;
    notifyListeners();
    await Future.wait([_audio.reset(), _video.pause()]);
  }

  Future<void> _stopPlayback() async {
    await Future.wait([_audio.stop(), _video.pause()]);
  }

  void _setReady(bool value) {
    if (_isReady == value) return;
    _isReady = value;
    notifyListeners();
  }

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    notifyListeners();
  }

  void _setReadyAndStopLoading() {
    if (_isReady && !_isLoading) return;
    _isReady = true;
    _isLoading = false;
    notifyListeners();
  }

  @override
  @disposeMethod
  void dispose() {
    _generation++;
    _audio.dispose();
    _video.dispose();
    super.dispose();
  }
}
