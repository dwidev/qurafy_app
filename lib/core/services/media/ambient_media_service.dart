import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:video_player/video_player.dart';

import '../audio/ambient_audio_service.dart';
import 'ambient_video_player_service.dart';

/// Satu pintu untuk suara latar: audio dan video dimuat bersamaan.
///
/// Suara latar dianggap siap begitu audionya berbunyi; video menyusul sebagai
/// hiasan dan tidak menahan pemutaran. Tanpa ini, pengguna menunggu unduhan MP4
/// penuh sebelum mendengar apa pun.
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

    final audioTask = _audio.prepare(url: audioUrl, volume: volume).then((
      prepared,
    ) async {
      if (!_active(generation)) return;
      if (!prepared) {
        await stop();
        return;
      }
      final started = await _audio.start();
      if (!_active(generation)) return;
      if (!started) {
        await stop();
        return;
      }
      _setReadyAndStopLoading();
    });

    final videoTask = _video.prepare(videoUrl).then((prepared) async {
      if (!prepared || !_active(generation)) return;
      _exposeController = true;
      notifyListeners();
      await _video.play();
    });

    await Future.wait([audioTask, videoTask]);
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
