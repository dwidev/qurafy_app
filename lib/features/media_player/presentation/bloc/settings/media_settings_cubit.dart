import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../../core/services/audio/chapter_audio_player_service.dart';
import '../../../../../core/services/media/ambient_media_service.dart';
import '../../../domain/entities/media_settings.dart';
import '../../../domain/entities/player_repeat_mode.dart';
import '../../../domain/repositories/media_settings_repository.dart';
import 'media_settings_state.dart';

/// Preferensi pemutaran: pengulangan, kecepatan, lanjut otomatis, timer tidur,
/// dan audio latar belakang.
///
/// Nilai yang bertahan di perangkat dibaca sekali di constructor lalu ditulis
/// ulang setiap berubah. Timer tidur tidak dipersist karena hanya berlaku untuk
/// sesi mendengarkan saat ini.
@injectable
class MediaSettingsCubit extends Cubit<MediaSettingsState> {
  final ChapterAudioPlayerService _player;
  final AmbientMediaService _ambientMedia;
  final MediaSettingsRepository _repository;

  Timer? _sleepTimer;
  DateTime? _sleepDeadline;

  MediaSettingsCubit(this._player, this._ambientMedia, this._repository)
    : super(const MediaSettingsState()) {
    final settings = _repository.readSettings();
    emit(
      state.copyWith(
        repeatMode: settings.repeatMode,
        speed: settings.speed,
        autoNext: settings.autoNext,
        backgroundAudioEnabled: settings.backgroundAudioEnabled,
      ),
    );
    unawaited(_player.setLoopMode(_loopModeOf(settings.repeatMode)));
    unawaited(_player.setSpeed(settings.speed));
  }

  void setRepeatMode(PlayerRepeatMode mode) {
    emit(state.copyWith(repeatMode: mode));
    unawaited(_player.setLoopMode(_loopModeOf(mode)));
    _persist();
  }

  void setSpeed(double speed) {
    emit(state.copyWith(speed: speed));
    unawaited(_player.setSpeed(speed));
    _persist();
  }

  bool toggleAutoNext() {
    final enabled = !state.autoNext;
    emit(state.copyWith(autoNext: enabled));
    _persist();
    return enabled;
  }

  void setBackgroundAudio(bool enabled) {
    emit(state.copyWith(backgroundAudioEnabled: enabled));
    _persist();
  }

  void _persist() {
    unawaited(
      _repository.saveSettings(
        MediaSettings(
          repeatMode: state.repeatMode,
          speed: state.speed,
          autoNext: state.autoNext,
          backgroundAudioEnabled: state.backgroundAudioEnabled,
        ),
      ),
    );
  }

  /// [minutes] `null` mematikan timer. Nilai `0` juga dianggap mati.
  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;

    if (minutes == null || minutes <= 0) {
      _sleepDeadline = null;
      emit(state.copyWith(sleepTimerMinutes: () => null));
      return;
    }

    _sleepDeadline = DateTime.now().add(Duration(minutes: minutes));
    emit(state.copyWith(sleepTimerMinutes: () => minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), _fireSleepTimer);
  }

  /// Dipanggil saat app kembali ke depan. Timer Dart bisa tertunda selama app
  /// di-suspend OS, jadi deadline dicek ulang begitu app aktif.
  void checkSleepTimer() {
    final deadline = _sleepDeadline;
    if (deadline == null || isClosed) return;
    if (DateTime.now().isBefore(deadline)) return;
    _fireSleepTimer();
  }

  void _fireSleepTimer() {
    if (isClosed) return;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepDeadline = null;
    unawaited(_player.pause());
    unawaited(_ambientMedia.pause());
    emit(state.copyWith(sleepTimerMinutes: () => null));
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
