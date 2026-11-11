import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/services/audio/ambient_audio_service.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../quran/domain/entities/reciter.dart';
import '../../../../quran/domain/entities/surah.dart';
import '../../../../quran/domain/usecases/get_chapters_use_case.dart';
import '../../../../quran/domain/usecases/get_recitations_use_case.dart';
import '../../../domain/entities/ambient_media.dart';
import '../../../domain/entities/ambient_sound.dart';
import '../../../domain/entities/player_track.dart';
import 'media_player_state.dart';

/// State pemutar murottal per surah.
///
/// Iterasi ini baru UI: daftar qari & surah diambil dari API, sementara posisi
/// putar dan perpindahan track disimulasikan lewat timer. Playback nyata
/// menyusul di endpoint chapter audio.
@injectable
class MediaPlayerCubit extends Cubit<MediaPlayerState> {
  final GetRecitationsUseCase _getRecitations;
  final GetChaptersUseCase _getChapters;
  final AmbientAudioService _ambientAudio;

  Timer? _ticker;

  MediaPlayerCubit(this._getRecitations, this._getChapters, this._ambientAudio)
    : super(const MediaPlayerState()) {
    load();
  }

  Future<void> load() async {
    emit(state.copyWith(status: MediaPlayerStatus.loading));

    var errorMessage = '';
    var reciters = const <Reciter>[];
    var surahs = const <Surah>[];

    final recitationsResult = await _getRecitations('id');
    recitationsResult.fold(
      (failure) => errorMessage = failure.message,
      // Disalin ke List<Reciter>: hasil usecase bertipe runtime
      // List<ReciterModel>, dan `firstWhere(..., orElse:)` di bawah akan
      // menuntut orElse mengembalikan ReciterModel bila list tidak disalin.
      (value) => reciters = List<Reciter>.of(value),
    );

    final chaptersResult = await _getChapters(const NoParams());
    chaptersResult.fold(
      (failure) =>
          errorMessage = errorMessage.isEmpty ? failure.message : errorMessage,
      (value) => surahs = List<Surah>.of(value),
    );

    if (isClosed) return;

    if (reciters.isEmpty || surahs.isEmpty) {
      emit(
        state.copyWith(
          status: MediaPlayerStatus.error,
          errorMessage: errorMessage.isEmpty
              ? 'Daftar murottal tidak tersedia'
              : errorMessage,
        ),
      );
      return;
    }

    final reciter = reciters.firstWhere(
      (r) => r.id == 7,
      orElse: () => reciters.first,
    );
    final queue = _buildQueue(surahs, reciter);
    final startIndex = queue.indexWhere((t) => t.surah.number == 1);
    final index = startIndex == -1 ? 0 : startIndex;

    emit(
      state.copyWith(
        status: MediaPlayerStatus.ready,
        errorMessage: '',
        reciters: reciters,
        queue: queue,
        currentIndex: index,
        isPlaying: false,
        position: Duration.zero,
      ),
    );
  }

  /// `shortcut: durasi track ditaksir 20 detik per ayat; ganti dengan duration
  /// dari endpoint chapter audio saat playback nyata dipasang.`
  List<PlayerTrack> _buildQueue(List<Surah> surahs, Reciter reciter) {
    return surahs
        .map(
          (surah) => PlayerTrack(
            surah: surah,
            reciter: reciter,
            duration: Duration(seconds: surah.totalVerses * 20),
          ),
        )
        .toList();
  }

  void togglePlay() {
    if (state.status != MediaPlayerStatus.ready) return;

    if (state.isPlaying) {
      _pause();
      return;
    }

    final atEnd =
        state.duration > Duration.zero && state.position >= state.duration;
    emit(
      state.copyWith(
        isPlaying: true,
        position: atEnd ? Duration.zero : state.position,
      ),
    );
    _startTicker();
  }

  void _pause() {
    _stopTicker();
    emit(state.copyWith(isPlaying: false));
  }

  void seek(Duration position) {
    final clamped = position < Duration.zero
        ? Duration.zero
        : (position > state.duration ? state.duration : position);
    emit(state.copyWith(position: clamped));
  }

  void next() {
    if (state.currentIndex >= state.queue.length - 1) {
      _playIndex(0);
      return;
    }
    _playIndex(state.currentIndex + 1);
  }

  /// Tombol sebelumnya mengikuti kebiasaan pemutar musik: kembali ke awal
  /// track dulu bila sudah lewat beberapa detik.
  void previous() {
    if (state.position.inSeconds > 3) {
      emit(state.copyWith(position: Duration.zero));
      return;
    }
    if (state.currentIndex == 0) {
      emit(state.copyWith(position: Duration.zero));
      return;
    }
    _playIndex(state.currentIndex - 1);
  }

  void selectSurah(int index) {
    if (index < 0 || index >= state.queue.length) return;
    _playIndex(index);
  }

  void selectReciter(Reciter reciter) {
    final tracks = state.queue
        .map((track) => track.copyWith(reciter: reciter))
        .toList();
    emit(state.copyWith(queue: tracks));
  }

  void setRepeatMode(PlayerRepeatMode mode) {
    emit(state.copyWith(repeatMode: mode));
  }

  void setSpeed(double speed) {
    emit(state.copyWith(speed: speed));
  }

  void toggleAutoNext() {
    emit(state.copyWith(autoNext: !state.autoNext));
  }

  void setAmbient(AmbientSound sound) {
    if (state.ambient == sound) return;
    emit(state.copyWith(ambient: sound));
    _applyAmbient();
  }

  void setAmbientVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0).toDouble();
    emit(state.copyWith(ambientVolume: clamped));
    unawaited(_ambientAudio.setVolume(clamped));
  }

  /// Menyesuaikan audio latar dengan pilihan terbaru. Bila jenis suara tidak
  /// punya klip, pemutar latar dihentikan.
  void _applyAmbient() {
    final url = ambientMediaCatalog[state.ambient]?.audioUrl;
    if (url == null) {
      unawaited(_ambientAudio.stop());
      return;
    }
    unawaited(_ambientAudio.play(url: url, volume: state.ambientVolume));
  }

  void setSleepTimer(int? minutes) {
    emit(state.copyWith(sleepTimerMinutes: () => minutes));
  }

  void _playIndex(int index) {
    emit(state.copyWith(currentIndex: index, position: Duration.zero));
    if (!state.isPlaying) {
      emit(state.copyWith(isPlaying: true));
    }
    _startTicker();
  }

  void _startTicker() {
    _stopTicker();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _tick() {
    if (isClosed || !state.isPlaying) return;

    final step = Duration(milliseconds: (1000 * state.speed).round());
    final nextPosition = state.position + step;
    if (nextPosition >= state.duration) {
      _handleTrackEnd();
      return;
    }
    emit(state.copyWith(position: nextPosition));
  }

  void _handleTrackEnd() {
    switch (state.repeatMode) {
      case PlayerRepeatMode.one:
        emit(state.copyWith(position: Duration.zero));
        return;
      case PlayerRepeatMode.all:
        _playIndex(
          state.currentIndex >= state.queue.length - 1
              ? 0
              : state.currentIndex + 1,
        );
        return;
      case PlayerRepeatMode.off:
        if (state.autoNext && state.currentIndex < state.queue.length - 1) {
          _playIndex(state.currentIndex + 1);
          return;
        }
        _stopTicker();
        emit(state.copyWith(isPlaying: false, position: state.duration));
        return;
    }
  }

  @override
  Future<void> close() {
    _stopTicker();
    unawaited(_ambientAudio.stop());
    return super.close();
  }
}
