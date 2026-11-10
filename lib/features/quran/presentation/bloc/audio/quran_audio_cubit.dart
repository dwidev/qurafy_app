import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

import 'quran_audio_state.dart';

@injectable
class QuranAudioCubit extends Cubit<QuranAudioState> {
  /// Pesan yang ditampilkan toast saat audio gagal dimuat.
  static const _audioErrorMessage =
      'Audio tidak bisa diputar, coba beberapa saat lagi';

  final QuranAudioPlayerService _audioService;
  late final StreamSubscription _playerStateSub;
  late final StreamSubscription _verseSub;
  late final StreamSubscription _wordSub;
  late final StreamSubscription _positionSub;
  late final StreamSubscription _durationSub;

  QuranAudioCubit(this._audioService) : super(const QuranAudioState()) {
    _initSubscriptions();
  }

  void _initSubscriptions() {
    _playerStateSub = _audioService.playerStateStream.listen((state) {
      final isCompleted = state.processingState == ProcessingState.completed;
      final isBuffering =
          state.processingState == ProcessingState.buffering ||
          state.processingState == ProcessingState.loading;

      // just_audio leaves `playing` true when a playlist runs out, so the
      // player must be stopped explicitly; otherwise the last badge keeps
      // showing the stop icon after the recitation ends.
      if (isCompleted) {
        _audioService.stop();
        emit(
          this.state.copyWith(
            isPlaying: false,
            isBuffering: false,
            isCompleted: true,
            activeVerse: () => null,
            activeWordPosition: () => null,
          ),
        );
        return;
      }

      emit(
        this.state.copyWith(
          isPlaying: state.playing,
          isBuffering: isBuffering,
          isCompleted: false,
        ),
      );
    });

    _verseSub = _audioService.activeVerseStream.listen((verse) {
      emit(
        state.copyWith(
          activeVerse: () => verse,
          activeWordPosition: () => null,
        ),
      );
    });

    _wordSub = _audioService.activeWordPositionStream.listen((wordPos) {
      // Sertakan posisi player terkini: event kata dan event posisi datang dari
      // dua stream terpisah, sehingga tanpa ini sapuan kata baru bisa memakai
      // posisi tick sebelumnya dan tertinggal dari audio.
      emit(
        state.copyWith(
          activeWordPosition: () => wordPos,
          position: _audioService.player.position,
        ),
      );
    });

    _positionSub = _audioService.positionStream.listen((pos) {
      emit(state.copyWith(position: pos));
    });

    _durationSub = _audioService.durationStream.listen((dur) {
      emit(state.copyWith(duration: dur ?? Duration.zero));
    });
  }

  /// Memulai playlist baru. Ayat aktif lama dikosongkan lebih dulu supaya
  /// pembaca tidak sempat menggulir ke ayat yang sudah tidak diputar.
  Future<void> playVerses(List<Verse> verses, {int initialIndex = 0}) async {
    emit(
      state.copyWith(
        playlist: verses,
        activeVerse: () => null,
        activeWordPosition: () => null,
        errorMessage: () => null,
      ),
    );
    final played = await _audioService.playVerseList(
      verses,
      startIndex: initialIndex,
    );
    if (isClosed || played) return;
    emit(state.copyWith(errorMessage: () => _audioErrorMessage));
  }

  /// Menambahkan ayat halaman berikutnya ke playlist yang aktif, supaya
  /// pemutaran berlanjut melewati batas halaman.
  Future<void> appendVerses(List<Verse> verses) async {
    if (state.playlist.isEmpty) return;
    final appended = await _audioService.appendVerses(verses);
    if (isClosed || appended.isEmpty) return;
    if (state.playlist.isEmpty) return;
    emit(state.copyWith(playlist: [...state.playlist, ...appended]));
  }

  Future<void> playSingleVerse(Verse verse) async {
    emit(state.copyWith(playlist: [verse], errorMessage: () => null));
    final played = await _audioService.playVerse(verse);
    if (isClosed || played) return;
    emit(state.copyWith(errorMessage: () => _audioErrorMessage));
  }

  Future<void> togglePlayPause() async {
    await _audioService.togglePlay();
  }

  Future<void> play() async {
    await _audioService.play();
  }

  Future<void> pause() async {
    await _audioService.pause();
  }

  Future<void> stop() async {
    if (isClosed) return;
    emit(
      state.copyWith(
        activeVerse: () => null,
        activeWordPosition: () => null,
        isPlaying: false,
        playlist: const [],
      ),
    );
    await _audioService.stop();
  }

  Future<void> next() async {
    await _audioService.seekToNext();
  }

  Future<void> previous() async {
    await _audioService.seekToPrevious();
  }

  Future<void> seek(Duration position) async {
    await _audioService.seek(position);
  }

  @override
  Future<void> close() {
    _playerStateSub.cancel();
    _verseSub.cancel();
    _wordSub.cancel();
    _positionSub.cancel();
    _durationSub.cancel();
    return super.close();
  }
}
