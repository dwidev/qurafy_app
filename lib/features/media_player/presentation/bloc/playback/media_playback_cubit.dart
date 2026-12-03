import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../../core/services/audio/chapter_audio_player_service.dart';
import '../../../../../core/services/audio/playable_audio_track.dart';
import '../../../../../core/services/media/ambient_media_service.dart';
import '../../../domain/entities/ambient_media.dart';
import '../../../domain/entities/ambient_sound.dart';
import '../../../domain/entities/player_track.dart';
import '../../../domain/repositories/media_settings_repository.dart';
import 'media_playback_state.dart';

/// Mengurus audio + video: memutar antrean, posisi, dan suara latar.
///
/// Antrean datang dari `MediaCatalogCubit` lewat [setQueue]; preferensi
/// kecepatan/pengulangan diterapkan oleh `MediaSettingsCubit` ke service yang
/// sama.
@injectable
class MediaPlaybackCubit extends Cubit<MediaPlaybackState> {
  final ChapterAudioPlayerService _player;
  final AmbientMediaService _ambientMedia;
  final MediaSettingsRepository _settings;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  List<PlayerTrack> _queue = const [];
  bool _autoNext = true;
  bool _isChangingTrack = false;
  bool _wasPlayingBeforeBackground = false;
  bool _ambientWasActiveBeforeBackground = false;
  Duration _lastEmittedPosition = Duration.zero;

  MediaPlaybackCubit(this._player, this._ambientMedia, this._settings)
    : super(const MediaPlaybackState()) {
    final settings = _settings.readSettings();
    emit(
      state.copyWith(
        quranVolume: settings.quranVolume,
        ambientVolume: settings.ambientVolume,
      ),
    );
    unawaited(_player.setVolume(settings.quranVolume));
    unawaited(_ambientMedia.setVolume(settings.ambientVolume));

    _bindPlayer();
    _ambientMedia.addListener(_onAmbientMediaChanged);
  }

  void _bindPlayer() {
    _subscriptions
      ..add(
        _player.playerStateStream.listen((playerState) {
          if (isClosed) return;
          final isPlaying =
              playerState.playing &&
              playerState.processingState != ProcessingState.completed;
          if (isPlaying != state.isPlaying) {
            emit(state.copyWith(isPlaying: isPlaying));
            unawaited(
              isPlaying ? _ambientMedia.resume() : _ambientMedia.pause(),
            );
          }
        }),
      )
      ..add(
        _player.positionStream.listen((position) {
          if (isClosed) return;
          final delta = (position - _lastEmittedPosition).abs();
          if (delta < const Duration(milliseconds: 400) &&
              position != Duration.zero) {
            return;
          }
          _lastEmittedPosition = position;
          emit(state.copyWith(position: position));
        }),
      )
      ..add(
        _player.currentIndexStream.listen((index) {
          if (isClosed || index == null || _isChangingTrack) return;
          if (index == state.currentIndex) return;
          emit(
            state.copyWith(
              currentIndex: index,
              currentTrack: () => _trackAt(index),
              position: Duration.zero,
            ),
          );
          if (!_autoNext) unawaited(_player.pause());
        }),
      )
      ..add(
        _player.player.errorStream.listen((error) {
          if (isClosed) return;
          emit(
            state.copyWith(
              status: MediaPlaybackStatus.error,
              errorMessage: '',
              errorCode: () => MediaPlaybackErrorCode.playFailed,
            ),
          );
          debugPrint('Chapter audio error: $error');
        }),
      );
  }

  /// Memasang antrean dari katalog. Track yang sedang diputar dipertahankan
  /// bila surah yang sama ada di qari baru.
  ///
  /// [playChapterNumber] dipakai saat membuka surah dari riwayat: antrean
  /// dimulai pada surah itu dan langsung berbunyi setelah audio siap.
  Future<void> setQueue(
    List<PlayerTrack> tracks, {
    int? playChapterNumber,
  }) async {
    if (isClosed || tracks.isEmpty) return;

    final previousChapter = state.currentTrack?.surah.number;
    _queue = tracks;

    emit(state.copyWith(status: MediaPlaybackStatus.loading));

    var startIndex = 0;
    if (playChapterNumber != null) {
      final found = tracks.indexWhere(
        (track) => track.surah.number == playChapterNumber,
      );
      if (found != -1) startIndex = found;
    } else if (previousChapter != null) {
      final found = tracks.indexWhere(
        (track) => track.surah.number == previousChapter,
      );
      if (found != -1) startIndex = found;
    }

    final playable = tracks
        .map(
          (track) => PlayableAudioTrack(
            id: '${track.reciter.id}-${track.surah.number}',
            url: track.audioUrl,
            title: track.surah.name,
            album: track.reciter.displayName,
            duration: track.duration,
            reciterId: track.reciter.id,
          ),
        )
        .toList(growable: false);

    _isChangingTrack = true;
    var loaded = false;
    try {
      loaded = await _player.loadQueue(playable, initialIndex: startIndex);
    } finally {
      _isChangingTrack = false;
    }

    if (isClosed) return;
    if (!loaded) {
      emit(
        state.copyWith(
          status: MediaPlaybackStatus.error,
          errorMessage: '',
          errorCode: () => MediaPlaybackErrorCode.loadFailed,
        ),
      );
      return;
    }

    _lastEmittedPosition = Duration.zero;
    emit(
      state.copyWith(
        status: MediaPlaybackStatus.ready,
        errorMessage: '',
        errorCode: () => null,
        currentIndex: startIndex,
        currentTrack: () => tracks[startIndex],
        position: Duration.zero,
        isPlaying: false,
      ),
    );

    if (playChapterNumber != null) playTrackAt(startIndex);
  }

  void setAutoNext(bool enabled) {
    _autoNext = enabled;
  }

  void togglePlay() {
    if (state.status != MediaPlaybackStatus.ready) return;
    if (state.isPlaying) {
      unawaited(_player.pause());
      return;
    }
    final atEnd =
        state.duration > Duration.zero && state.position >= state.duration;
    if (atEnd) unawaited(_player.seek(Duration.zero));
    unawaited(_player.play());
  }

  void seek(Duration position) {
    final duration = state.duration;
    final clamped = position < Duration.zero
        ? Duration.zero
        : (duration > Duration.zero && position > duration
              ? duration
              : position);
    _lastEmittedPosition = clamped;
    emit(state.copyWith(position: clamped));
    unawaited(_player.seek(clamped));
  }

  void next() {
    if (state.status != MediaPlaybackStatus.ready) return;
    if (state.currentIndex >= _queue.length - 1) {
      playTrackAt(0);
      return;
    }
    playTrackAt(state.currentIndex + 1);
  }

  /// Tombol sebelumnya kembali ke awal track dulu bila sudah lewat 3 detik.
  void previous() {
    if (state.status != MediaPlaybackStatus.ready) return;
    if (state.position.inSeconds > 3) {
      seek(Duration.zero);
      return;
    }
    if (state.currentIndex == 0) {
      seek(Duration.zero);
      return;
    }
    playTrackAt(state.currentIndex - 1);
  }

  void playTrackAt(int index) {
    if (index < 0 || index >= _queue.length) return;
    _isChangingTrack = true;
    _lastEmittedPosition = Duration.zero;
    emit(
      state.copyWith(
        currentIndex: index,
        currentTrack: () => _queue[index],
        position: Duration.zero,
        isPlaying: true,
      ),
    );
    unawaited(_playIndex(index));
  }

  Future<void> _playIndex(int index) async {
    try {
      await _player.playTrackAt(index);
    } finally {
      _isChangingTrack = false;
    }
  }

  void setAmbient(AmbientSound sound) {
    if (state.ambient == sound) return;
    emit(state.copyWith(ambient: sound));
    _applyAmbient();
  }

  /// Tap pilihan yang sedang aktif berarti mematikan suara latar.
  void toggleAmbient(AmbientSound sound) {
    if (sound == AmbientSound.none) {
      setAmbient(AmbientSound.none);
      return;
    }
    setAmbient(state.ambient == sound ? AmbientSound.none : sound);
  }

  void setAmbientVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0).toDouble();
    emit(state.copyWith(ambientVolume: clamped));
    unawaited(_ambientMedia.setVolume(clamped));
  }

  void setQuranVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0).toDouble();
    emit(state.copyWith(quranVolume: clamped));
    unawaited(_player.setVolume(clamped));
  }

  void persistVolumes() {
    unawaited(
      _settings.saveVolumes(
        quranVolume: state.quranVolume,
        ambientVolume: state.ambientVolume,
      ),
    );
  }

  /// Dipanggil saat aplikasi masuk ke latar belakang.
  ///
  /// Bila background audio tidak diizinkan, kedua player dijeda — jadi suara
  /// latar tidak tertinggal saat aplikasi ditinggalkan.
  void handleAppBackgrounded({
    required bool isPro,
    required bool backgroundEnabled,
  }) {
    if (backgroundEnabled && isPro) return;
    _wasPlayingBeforeBackground = state.isPlaying;
    _ambientWasActiveBeforeBackground = state.ambient != AmbientSound.none;
    unawaited(_player.pause());
    unawaited(_ambientMedia.stop());
  }

  /// Melanjutkan playback yang dijeda oleh lifecycle, bukan oleh pengguna.
  void handleAppResumed() {
    if (_wasPlayingBeforeBackground) unawaited(_player.play());
    if (_ambientWasActiveBeforeBackground) _applyAmbient();
    _wasPlayingBeforeBackground = false;
    _ambientWasActiveBeforeBackground = false;
  }

  /// Suara latar diputar lewat service; video dirender dari controller service.
  void _applyAmbient() {
    final media = ambientMediaCatalog[state.ambient];
    final audioUrl = media?.audioUrl;
    final videoUrl = media?.videoUrl;
    if (audioUrl == null || videoUrl == null) {
      unawaited(_ambientMedia.stop());
      return;
    }
    unawaited(
      _ambientMedia.play(
        audioUrl: audioUrl,
        videoUrl: videoUrl,
        volume: state.ambientVolume,
      ),
    );
  }

  void _onAmbientMediaChanged() {
    if (isClosed) return;
    emit(
      state.copyWith(
        isAmbientLoading: _ambientMedia.isLoading,
        ambientVideoController: () => _ambientMedia.videoController,
      ),
    );
  }

  PlayerTrack? _trackAt(int index) {
    if (index < 0 || index >= _queue.length) return null;
    return _queue[index];
  }

  @override
  Future<void> close() {
    _ambientMedia.removeListener(_onAmbientMediaChanged);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    unawaited(_player.stop());
    unawaited(_ambientMedia.release());
    return super.close();
  }
}
