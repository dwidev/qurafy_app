import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../../core/services/audio/chapter_audio_player_service.dart';
import '../../../domain/entities/player_repeat_mode.dart';
import 'media_settings_state.dart';

/// Preferensi pemutaran: pengulangan, kecepatan, lanjut otomatis, timer tidur,
/// dan audio latar belakang.
///
/// Nilai yang memengaruhi player langsung diterapkan ke
/// [ChapterAudioPlayerService]; cubit ini tidak menyimpan antrean atau posisi.
@injectable
class MediaSettingsCubit extends Cubit<MediaSettingsState> {
  final ChapterAudioPlayerService _player;

  Timer? _sleepTimer;

  MediaSettingsCubit(this._player) : super(const MediaSettingsState()) {
    unawaited(_player.setLoopMode(_loopModeOf(state.repeatMode)));
    unawaited(_player.setSpeed(state.speed));
  }

  void setRepeatMode(PlayerRepeatMode mode) {
    emit(state.copyWith(repeatMode: mode));
    unawaited(_player.setLoopMode(_loopModeOf(mode)));
  }

  void setSpeed(double speed) {
    emit(state.copyWith(speed: speed));
    unawaited(_player.setSpeed(speed));
  }

  bool toggleAutoNext() {
    final enabled = !state.autoNext;
    emit(state.copyWith(autoNext: enabled));
    return enabled;
  }

  void setBackgroundAudio(bool enabled) {
    emit(state.copyWith(backgroundAudioEnabled: enabled));
  }

  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    emit(state.copyWith(sleepTimerMinutes: () => minutes));

    if (minutes == null) return;
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      if (isClosed) return;
      unawaited(_player.pause());
      emit(state.copyWith(sleepTimerMinutes: () => null));
    });
  }

  LoopMode _loopModeOf(PlayerRepeatMode mode) {
    return switch (mode) {
      PlayerRepeatMode.off => LoopMode.off,
      PlayerRepeatMode.all => LoopMode.all,
      PlayerRepeatMode.one => LoopMode.one,
    };
  }

  @override
  Future<void> close() {
    _sleepTimer?.cancel();
    return super.close();
  }
}
