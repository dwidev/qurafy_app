import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import 'chapter_audio_player_service.dart';
import 'playable_audio_track.dart';

/// Jembatan antara [ChapterAudioPlayerService] dan `audio_service`.
///
/// Handler ini hanya mengurus satu player (chapter audio), sehingga player lain
/// di aplikasi — audio ayat, word audio, dan suara latar — tetap berjalan
/// seperti biasa. Kontrol notifikasi dan layar kunci diteruskan ke service.
@lazySingleton
class ChapterAudioHandler extends BaseAudioHandler with SeekHandler {
  final ChapterAudioPlayerService _service;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  ChapterAudioHandler(this._service) {
    _subscriptions
      ..add(
        _service.player.playbackEventStream.listen((_) => _broadcastState()),
      )
      ..add(
        _service.player.processingStateStream.listen((_) => _broadcastState()),
      )
      ..add(
        _service.currentIndexStream.listen(
          (_) => unawaited(_broadcastMediaItem()),
        ),
      )
      ..add(_service.tracksStream.listen(_broadcastQueue));
  }

  void _broadcastQueue(List<PlayableAudioTrack> tracks) {
    queue.add(
      tracks.map(ChapterAudioPlayerService.mediaItemOf).toList(growable: false),
    );
    unawaited(_broadcastMediaItem());
  }

  Future<void> _broadcastMediaItem() async {
    final track = _service.currentTrack;
    if (track == null) return;

    mediaItem.add(ChapterAudioPlayerService.mediaItemOf(track));

    final artUri = await _service.artUriFor(track.reciterId);
    if (artUri == null || _service.currentTrack?.id != track.id) return;
    mediaItem.add(ChapterAudioPlayerService.mediaItemOf(track, artUri: artUri));
  }

  void _broadcastState() {
    final playing = _service.player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: _processingStateOf(_service.player.processingState),
        playing: playing,
        updatePosition: _service.player.position,
        bufferedPosition: _service.player.bufferedPosition,
        speed: _service.player.speed,
      ),
    );
  }

  AudioProcessingState _processingStateOf(ProcessingState state) {
    return switch (state) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
  }

  @override
  Future<void> play() => _service.play();

  @override
  Future<void> pause() => _service.pause();

  @override
  Future<void> seek(Duration position) => _service.seek(position);

  @override
  Future<void> skipToNext() => _service.seekToNext();

  @override
  Future<void> skipToPrevious() => _service.seekToPrevious();

  @override
  Future<void> setSpeed(double speed) => _service.setSpeed(speed);

  @override
  Future<void> stop() async {
    await _service.stop();
    await super.stop();
  }

  /// `audio_service` membuat handler sekali; subscription dibersihkan di sini
  /// agar hot restart tidak menumpuk listener.
  @disposeMethod
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}
