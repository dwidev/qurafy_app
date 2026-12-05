import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show NotificationResponse;
import 'package:injectable/injectable.dart';

import '../../../../core/services/audio/adhan_audio_service.dart';
import '../../../../core/services/audio/audio_service_readiness.dart';
import '../../../../core/services/audio/chapter_audio_handler.dart';
import '../../../../core/services/base_notification_presenter.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_alarm.dart';
import '../../domain/entities/prayer_schedule.dart';
import '../../domain/repositories/prayer_alarm_scheduler.dart';
import '../../domain/services/prayer_alarm_planner.dart';
import '../../domain/usecases/get_adhan_settings_use_case.dart';
import '../../domain/usecases/get_prayer_week_schedule_use_case.dart';
import '../../domain/usecases/save_adhan_settings_use_case.dart';
import '../../domain/usecases/sync_prayer_alarms_use_case.dart';
import 'adhan_event.dart';
import 'adhan_state.dart';

/// Menyatukan preferensi suara sholat, penjadwalan alarm sistem, dan
/// pemutaran adzan di dalam aplikasi.
///
/// Timer hanya berlaku selama aplikasi hidup. Saat aplikasi di latar belakang
/// atau dimatikan, bunyi diserahkan ke layanan notifikasi sistem, jadi tidak
/// ada audio yang dicoba diputar dari proses yang sudah di-suspend.
@injectable
class AdhanBloc extends Bloc<AdhanEvent, AdhanState> {
  final GetAdhanSettingsUseCase _getSettings;
  final SaveAdhanSettingsUseCase _saveSettings;
  final SyncPrayerAlarmsUseCase _syncAlarms;
  final GetPrayerWeekScheduleUseCase _getWeek;
  final PrayerAlarmScheduler _scheduler;
  final AdhanAudioService _audio;
  final ChapterAudioHandler _chapterHandler;

  Timer? _timer;
  StreamSubscription<NotificationResponse>? _responses;

  AdhanBloc(
    this._getSettings,
    this._saveSettings,
    this._syncAlarms,
    this._getWeek,
    this._scheduler,
    this._audio,
    this._chapterHandler,
  ) : super(const AdhanState()) {
    on<AdhanLoadRequested>(_onLoad);
    on<AdhanSettingsChanged>(_onSettingsChanged);
    on<AdhanPlayRequested>(_onPlay);
    on<AdhanStopRequested>(_onStop);
    on<AdhanNoticeDismissed>(_onNoticeDismissed);
    on<AdhanExactAlarmPermissionRequested>(_onExactAlarmRequested);
    on<AdhanTestScheduled>(_onTestScheduled);
    on<AdhanTestPlayRequested>(_onTestPlay);

    _responses = BaseNotificationPresenter.globalResponses.listen(_onResponse);
  }

  Future<void> _onLoad(
    AdhanLoadRequested event,
    Emitter<AdhanState> emit,
  ) async {
    final settings = (await _getSettings(const NoParams()))
        .getOrElse((_) => const AdhanSettings());
    final audioAvailable = await _audio.isAvailable();
    final needsExactAlarm = !await _scheduler.canExactAlarm();

    emit(
      AdhanState(
        isLoading: false,
        settings: settings,
        audioAvailable: audioAvailable,
        needsExactAlarm: needsExactAlarm,
        noticeType: _audioNoticeType(settings, audioAvailable),
      ),
    );

    await _syncAlarmsQuietly(settings, event.language);
    await _armTimer();

    final launchPayload = await _scheduler.consumeLaunchPayload();
    _requestPlayback(launchPayload);
  }

  Future<void> _onSettingsChanged(
    AdhanSettingsChanged event,
    Emitter<AdhanState> emit,
  ) async {
    emit(state.copyWith(settings: event.settings, clearNotice: true));

    final wasEnabled = state.settings.enabled;
    await _saveSettings(event.settings);

    if (!wasEnabled && event.settings.enabled && state.needsExactAlarm) {
      final granted = await _scheduler.requestExactAlarmPermission();
      emit(state.copyWith(needsExactAlarm: !granted));
    }

    await _syncAlarmsQuietly(event.settings, event.language);
    await _armTimer();
  }

  Future<void> _onPlay(
    AdhanPlayRequested event,
    Emitter<AdhanState> emit,
  ) async {
    if (state.playingPrayer != null) return;
    if (!event.ignoreSettings &&
        !state.settings.playsSoundInApp(event.prayer)) {
      return;
    }

    // Handler chapter dipakai untuk menjeda/melanjutkan audio saat adzan.
    // Inisialisasinya berjalan setelah frame pertama, jadi tunggu sebentar;
    // bila gagal, beri tahu pengguna alih-alih menggantung atau melempar.
    if (!await AudioServiceReadiness.waitUntilReady()) {
      emit(
        state.copyWith(
          noticeType: AdhanNoticeType.audioMissingOnPlay,
          clearPlaying: true,
        ),
      );
      return;
    }

    final wasPlaying = _chapterHandler.playbackState.value.playing;
    if (wasPlaying) await _chapterHandler.pause();

    emit(state.copyWith(playingPrayer: event.prayer, clearNotice: true));

    final played = await _audio.play();
    if (wasPlaying) await _chapterHandler.play();

    if (state.playingPrayer != event.prayer) return;
    emit(
      state.copyWith(
        clearPlaying: true,
        noticeType: played ? null : AdhanNoticeType.audioMissingOnPlay,
      ),
    );
  }

  Future<void> _onStop(
    AdhanStopRequested event,
    Emitter<AdhanState> emit,
  ) async {
    await _audio.stop();
    emit(state.copyWith(clearPlaying: true));
  }

  Future<void> _onExactAlarmRequested(
    AdhanExactAlarmPermissionRequested event,
    Emitter<AdhanState> emit,
  ) async {
    final granted = await _scheduler.requestExactAlarmPermission();
    emit(state.copyWith(needsExactAlarm: !granted));
    if (granted) await _syncAlarmsQuietly(state.settings, event.language);
  }

  void _onNoticeDismissed(AdhanNoticeDismissed event, Emitter emit) {
    emit(state.copyWith(clearNotice: true));
  }

  void _onTestPlay(AdhanTestPlayRequested event, Emitter<AdhanState> emit) {
    add(const AdhanPlayRequested(PrayerType.dzuhur, ignoreSettings: true));
  }

  Future<void> _onTestScheduled(
    AdhanTestScheduled event,
    Emitter<AdhanState> emit,
  ) async {
    final days = (await _getWeek(1)).getOrElse((_) => const []);
    final location = days.isEmpty ? 'Indonesia' : days.first.locationName;

    await _scheduler.initialize(language: event.language);
    await _scheduler.schedule(
      alarms: [
        PrayerAlarm(
          id: PrayerAlarmPlanner.lastNotificationId,
          prayer: PrayerType.dzuhur,
          time: DateTime.now().add(const Duration(seconds: 10)),
        ),
      ],
      settings: state.settings.copyWith(
        enabled: true,
        mode: PrayerSoundMode.adhan,
      ),
      locationName: location,
      language: event.language,
      audibleInForeground: true,
    );

    emit(state.copyWith(noticeType: AdhanNoticeType.testScheduled));
  }

  /// Memasang timer ke waktu sholat aktif berikutnya, bila ada.
  Future<void> _armTimer() async {
    _timer?.cancel();
    if (!state.settings.enabled) return;

    final days = (await _getWeek(2)).getOrElse((_) => const []);
    if (days.isEmpty) return;

    final now = DateTime.now();
    final alarm = PrayerAlarmPlanner.nextAlarm(
      days,
      settings: state.settings,
      now: now,
    );
    if (alarm == null) return;

    final delay = alarm.time.difference(now);
    if (delay.isNegative) return;

    _timer = Timer(delay, () {
      if (PrayerAlarmPlanner.isPlayable(alarm.time, DateTime.now())) {
        add(AdhanPlayRequested(alarm.prayer));
      }
      _armTimer();
    });
  }

  Future<void> _syncAlarmsQuietly(
    AdhanSettings settings,
    String language,
  ) async {
    final result = await _syncAlarms(
      SyncPrayerAlarmsParams(settings: settings, language: language),
    );
    result.fold(
      (failure) => add(AdhanLoadRequested(language: language)),
      (_) {},
    );
  }

  AdhanNoticeType? _audioNoticeType(
    AdhanSettings settings,
    bool audioAvailable,
  ) {
    if (!settings.enabled) return null;
    if (settings.mode != PrayerSoundMode.adhan) return null;
    if (audioAvailable) return null;
    return AdhanNoticeType.audioMissingOnLoad;
  }

  ({PrayerType prayer, DateTime? scheduledAt})? _alarmFromPayload(
    String? payload,
  ) {
    if (payload == null || payload.isEmpty) return null;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return null;
      final name = decoded['prayer'];
      final scheduledAt = decoded['scheduledAt'];
      for (final prayer in AdhanSettings.fivePrayers) {
        if (prayer.name == name) {
          return (
            prayer: prayer,
            scheduledAt: scheduledAt is int
                ? DateTime.fromMillisecondsSinceEpoch(scheduledAt)
                : null,
          );
        }
      }
    } catch (error) {
      debugPrint('[Adhan] payload tidak dikenal: $error');
    }
    return null;
  }

  /// Putar adzan dari notifikasi hanya bila masih dalam batas telat; selain itu
  /// ketukan notifikasi cukup membuka aplikasi.
  void _requestPlayback(String? payload) {
    final alarm = _alarmFromPayload(payload);
    if (alarm == null) return;

    if (!PrayerAlarmPlanner.isPlayable(alarm.scheduledAt, DateTime.now())) {
      return;
    }

    add(AdhanPlayRequested(alarm.prayer));
  }

  void _onResponse(NotificationResponse response) {
    _requestPlayback(response.payload);
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _responses?.cancel();
    return super.close();
  }
}
