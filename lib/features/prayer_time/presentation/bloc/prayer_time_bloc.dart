import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/services/widget_data_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_prayer_schedule_use_case.dart';
import '../../domain/usecases/get_prayer_week_schedule_use_case.dart';
import 'prayer_time_event.dart';
import 'prayer_time_state.dart';

@injectable
class PrayerTimeBloc extends Bloc<PrayerTimeEvent, PrayerTimeState> {
  final GetPrayerScheduleUseCase _getPrayerSchedule;
  final GetPrayerWeekScheduleUseCase _getPrayerWeekSchedule;
  final WidgetDataService _widgetData;
  Timer? _tickerTimer;
  Timer? _previewTimer;

  PrayerTimeBloc(
    this._getPrayerSchedule,
    this._getPrayerWeekSchedule,
    this._widgetData,
  ) : super(const PrayerTimeInitial()) {
    on<LoadPrayerTimeEvent>(_onLoadPrayerTime);
    on<PrayerTimeTickEvent>(_onPrayerTimeTick);
    on<SelectPreviewPrayerEvent>(_onSelectPreviewPrayer);
  }

  Future<void> _onLoadPrayerTime(
    LoadPrayerTimeEvent event,
    Emitter<PrayerTimeState> emit,
  ) async {
    if (state is! PrayerTimeLoaded || event.forceRefresh) {
      if (state is! PrayerTimeLoaded) {
        emit(const PrayerTimeLoading());
      }
    }

    final result = await _getPrayerSchedule(const NoParams());

    result.fold((failure) => emit(PrayerTimeError(failure.message)), (
      schedule,
    ) {
      final now = DateTime.now();
      emit(
        PrayerTimeLoaded(
          schedule: schedule.recalculateRemaining(now),
          lastUpdated: now,
        ),
      );
      _startTicker();
      unawaited(_syncWidgets());
    });
  }

  /// Menulis jadwal tujuh hari ke App Group supaya widget tetap akurat walau
  /// aplikasi tidak dibuka tiap hari. Kegagalan diabaikan: widget best-effort,
  /// bukan bagian alur ibadah.
  Future<void> _syncWidgets() async {
    final result = await _getPrayerWeekSchedule(const NoParams());
    result.fold((_) {}, (week) {
      unawaited(_widgetData.updatePrayerSchedule(week));
    });
  }

  void _onPrayerTimeTick(
    PrayerTimeTickEvent event,
    Emitter<PrayerTimeState> emit,
  ) {
    if (state is PrayerTimeLoaded) {
      final currentState = state as PrayerTimeLoaded;
      final now = event.currentTime ?? DateTime.now();

      // Jika waktu sekarang sudah melewati waktu sholat target berikutnya atau tanggal berganti,
      // lakukan reload jadwal lengkap untuk memperbarui siklus hari berikutnya
      final isPastNextPrayer = now.isAfter(
        currentState.schedule.nextPrayerTime,
      );
      final isDifferentDay = now.day != currentState.schedule.subuh.day;

      if (isPastNextPrayer || isDifferentDay) {
        add(const LoadPrayerTimeEvent(forceRefresh: true));
        return;
      }

      final updatedSchedule = currentState.schedule.recalculateRemaining(now);
      emit(currentState.copyWith(schedule: updatedSchedule, lastUpdated: now));
    }
  }

  void _onSelectPreviewPrayer(
    SelectPreviewPrayerEvent event,
    Emitter<PrayerTimeState> emit,
  ) {
    if (state is PrayerTimeLoaded) {
      final currentState = state as PrayerTimeLoaded;
      _previewTimer?.cancel();

      emit(currentState.copyWith(previewPrayer: () => event.prayerType));

      if (event.prayerType != null) {
        _previewTimer = Timer(const Duration(seconds: 3), () {
          add(const SelectPreviewPrayerEvent(null));
        });
      }
    }
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      add(const PrayerTimeTickEvent());
    });
  }

  @override
  Future<void> close() {
    _tickerTimer?.cancel();
    _previewTimer?.cancel();
    return super.close();
  }
}
