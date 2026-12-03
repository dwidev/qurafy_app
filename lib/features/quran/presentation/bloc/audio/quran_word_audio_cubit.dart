import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../../core/services/audio/quran_word_audio_player_service.dart';

/// Status siklus pemutaran audio per kata.
enum WordAudioStatus { idle, loading, playing, paused, completed, error }

/// State pemutar audio per kata.
class QuranWordAudioState extends Equatable {
  final WordAudioStatus status;
  final String? verseKey;
  final int? wordPosition;
  final Duration position;
  final Duration duration;
  final String? errorMessage;

  const QuranWordAudioState({
    this.status = WordAudioStatus.idle,
    this.verseKey,
    this.wordPosition,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.errorMessage,
  });

  bool get isPlaying => status == WordAudioStatus.playing;
  bool get isLoading => status == WordAudioStatus.loading;

  /// Rasio progres pemutaran audio dari 0.0 sampai 1.0.
  double get progress {
    if (duration == Duration.zero) return 0.0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  QuranWordAudioState copyWith({
    WordAudioStatus? status,
    String? verseKey,
    int? wordPosition,
    Duration? position,
    Duration? duration,
    String? errorMessage,
  }) {
    return QuranWordAudioState(
      status: status ?? this.status,
      verseKey: verseKey ?? this.verseKey,
      wordPosition: wordPosition ?? this.wordPosition,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    verseKey,
    wordPosition,
    position,
    duration,
    errorMessage,
  ];
}

/// Cubit pengelola pemutaran audio kata demi kata (Word-by-Word / WBW).
@injectable
class QuranWordAudioCubit extends Cubit<QuranWordAudioState> {
  final QuranWordAudioPlayerService _audioService;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;

  QuranWordAudioCubit(this._audioService) : super(const QuranWordAudioState()) {
    _initStreams();
  }

  void _initStreams() {
    _playerStateSub = _audioService.playerStateStream.listen((state) {
      if (isClosed) return;
      if (state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering) {
        emit(this.state.copyWith(status: WordAudioStatus.loading));
      } else if (state.processingState == ProcessingState.completed) {
        emit(
          this.state.copyWith(
            status: WordAudioStatus.completed,
            position: this.state.duration,
          ),
        );
      } else if (state.playing) {
        emit(this.state.copyWith(status: WordAudioStatus.playing));
      } else if (!state.playing &&
          this.state.status == WordAudioStatus.playing) {
        emit(this.state.copyWith(status: WordAudioStatus.paused));
      }
    });

    _positionSub = _audioService.positionStream.listen((pos) {
      if (isClosed) return;
      if (state.status != WordAudioStatus.playing &&
          state.status != WordAudioStatus.paused) {
        return;
      }
      emit(state.copyWith(position: pos));
    });

    _durationSub = _audioService.durationStream.listen((dur) {
      if (isClosed || dur == null) return;
      emit(state.copyWith(duration: dur));
    });
  }

  /// Memutar audio kata tertentu berdasarkan [verseKey] dan [wordPosition].
  Future<void> playWord(String verseKey, int wordPosition) async {
    final isSameWord =
        state.verseKey == verseKey && state.wordPosition == wordPosition;

    emit(
      state.copyWith(
        status: WordAudioStatus.loading,
        verseKey: verseKey,
        wordPosition: wordPosition,
        position: Duration.zero,
        duration: isSameWord ? state.duration : Duration.zero,
      ),
    );

    final success = await _audioService.playWord(
      verseKey: verseKey,
      wordPosition: wordPosition,
    );

    if (isClosed) return;
    if (!success) {
      emit(
        state.copyWith(
          status: WordAudioStatus.error,
          errorMessage: 'word_audio_playback_failed',
        ),
      );
    }
  }

  /// Beralih antara play dan pause untuk kata aktif.
  Future<void> togglePlayPause() async {
    if (state.status == WordAudioStatus.completed) {
      if (state.verseKey != null && state.wordPosition != null) {
        await playWord(state.verseKey!, state.wordPosition!);
      }
      return;
    }
    await _audioService.togglePlay();
  }

  /// Menghentikan pemutaran audio kata.
  Future<void> stop() async {
    await _audioService.stop();
    if (!isClosed) {
      emit(const QuranWordAudioState());
    }
  }

  @override
  Future<void> close() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _audioService.stop();
    return super.close();
  }
}
