import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

import 'quran_audio_state.dart';

@injectable
class QuranAudioCubit extends Cubit<QuranAudioState> {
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
      final isPlaying = state.playing;
      final isBuffering =
          state.processingState == ProcessingState.buffering ||
          state.processingState == ProcessingState.loading;
      final isCompleted = state.processingState == ProcessingState.completed;

      emit(
        this.state.copyWith(
          isPlaying: isPlaying,
          isBuffering: isBuffering,
          isCompleted: isCompleted,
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
      emit(state.copyWith(activeWordPosition: () => wordPos));
    });

    _positionSub = _audioService.positionStream.listen((pos) {
      emit(state.copyWith(position: pos));
    });

    _durationSub = _audioService.durationStream.listen((dur) {
      emit(state.copyWith(duration: dur ?? Duration.zero));
    });
  }

  Future<void> playVerses(List<Verse> verses, {int initialIndex = 0}) async {
    emit(state.copyWith(playlist: verses));
    await _audioService.playVerseList(verses, startIndex: initialIndex);
  }

  Future<void> playSingleVerse(Verse verse) async {
    emit(state.copyWith(playlist: [verse]));
    await _audioService.playVerse(verse);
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
    await _audioService.stop();
    emit(
      state.copyWith(
        activeVerse: () => null,
        activeWordPosition: () => null,
        isPlaying: false,
      ),
    );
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
