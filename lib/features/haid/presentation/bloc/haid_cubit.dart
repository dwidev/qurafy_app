import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/haid_pause.dart';
import '../../domain/entities/haid_period.dart';
import '../../domain/entities/haid_summary.dart';
import '../../domain/repositories/haid_status_reader.dart';
import '../services/haid_notification_center.dart';
import '../../domain/usecases/activate_haid_tracker_use_case.dart';
import '../../domain/usecases/create_haid_period_use_case.dart';
import '../../domain/usecases/delete_haid_period_use_case.dart';
import '../../domain/usecases/end_haid_period_use_case.dart';
import '../../domain/usecases/get_haid_periods_use_case.dart';
import '../../domain/usecases/get_haid_summary_use_case.dart';
import '../../domain/usecases/update_haid_period_use_case.dart';
import 'haid_state.dart';

/// Sumber state tracker haid untuk seluruh layar dan pembaca lintas fitur.
///
/// Semua data periode dan prediksi dimuat dari API lewat usecase. Mutasi
/// mengirim permintaan ke API lalu memuat ulang; kegagalan API menghasilkan
/// state error tanpa cadangan lokal.
@lazySingleton
class HaidCubit extends Cubit<HaidState> implements HaidStatusReader {
  static const String _loadFailedMessage =
      'Gagal memuat data haid dari server.';

  final GetHaidPeriodsUseCase _getPeriods;
  final GetHaidSummaryUseCase _getSummary;
  final CreateHaidPeriodUseCase _createPeriod;
  final UpdateHaidPeriodUseCase _updatePeriod;
  final DeleteHaidPeriodUseCase _deletePeriod;
  final ActivateHaidTrackerUseCase _activateTracker;
  final EndHaidPeriodUseCase _endHaid;
  final HaidNotificationCenter _notificationCenter;

  int _generation = 0;

  HaidCubit(
    this._getPeriods,
    this._getSummary,
    this._createPeriod,
    this._updatePeriod,
    this._deletePeriod,
    this._activateTracker,
    this._endHaid,
    this._notificationCenter,
  ) : super(const HaidState());

  @override
  bool get isActive => state.isActive;

  @override
  DateTime? get activeStart => state.activeStart;

  /// Memuat ulang periode dan summary dari server.
  Future<void> load() async {
    if (!state.enabled) return;
    final generation = ++_generation;
    emit(state.copyWith(status: HaidStatus.loading, errorMessage: null));

    final periodsResult = await _getPeriods(const NoParams());
    List<HaidPeriod>? periods;
    String? error;
    periodsResult.fold(
      (failure) => error = _failureMessage(failure.message),
      (value) => periods = value,
    );
    if (isClosed || generation != _generation) return;
    if (error != null || periods == null) {
      emit(
        state.copyWith(
          status: HaidStatus.failure,
          errorMessage: error ?? _loadFailedMessage,
        ),
      );
      return;
    }

    final summaryResult = await _getSummary(const NoParams());
    HaidSummary? summary;
    summaryResult.fold(
      (failure) => error = _failureMessage(failure.message),
      (value) => summary = value,
    );
    if (isClosed || generation != _generation) return;
    if (error != null || summary == null) {
      emit(
        state.copyWith(
          status: HaidStatus.failure,
          errorMessage: error ?? _loadFailedMessage,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: HaidStatus.ready,
        periods: periods,
        summary: summary,
        periodLengthDays:
            summary!.periodLengthDays?.clamp(3, 10) ?? state.periodLengthDays,
        errorMessage: null,
      ),
    );
  }

  /// Mengulang pemuatan setelah state error.
  Future<void> retry() => load();

  /// Menandai haid dimulai hari ini lewat API lalu memuat ulang data.
  Future<bool> startToday() async {
    if (!state.enabled || state.isActive) return false;
    final today = _dateOnly(DateTime.now());
    emit(state.copyWith(status: HaidStatus.loading, errorMessage: null));
    final result = await _createPeriod(
      CreateHaidPeriodParams(startedOn: today),
    );
    if (isClosed) return false;
    String? error;
    result.fold((failure) => error = _failureMessage(failure.message), (_) {});
    if (error != null) {
      _emitFailure(error!);
      return false;
    }
    return _reloadAfterMutation();
  }

  /// Menutup periode aktif hari ini lewat API selesai haid beserta pilihan
  /// penyesuaian rencana, lalu memuat ulang data.
  ///
  /// Bila selesai lebih cepat dari perkiraan H, notifikasi lokal versi haid
  /// ditampilkan mengikuti pola notifikasi selesai jeda manual.
  Future<bool> endHaid(
    HaidPlanAdjustment adjustment, {
    String language = 'id',
  }) async {
    final active = state.activePeriod;
    if (!state.isActive || active == null || active.id.isEmpty) return false;
    final today = _dateOnly(DateTime.now());
    final estimatedEnd = state.estimatedEnd;
    final endedEarly =
        estimatedEnd != null &&
        HaidPauseCalculator.endsEarlierThanEstimate(
          endedOn: today,
          estimatedEnd: estimatedEnd,
        );
    final generation = ++_generation;
    emit(state.copyWith(status: HaidStatus.loading, errorMessage: null));
    final result = await _endHaid(
      EndHaidPeriodParams(
        id: active.id,
        endedOn: today,
        planAdjustment: adjustment,
      ),
    );
    if (isClosed || generation != _generation) return false;
    String? error;
    HaidEndResult? ended;
    result.fold(
      (failure) => error = _failureMessage(failure.message),
      (value) => ended = value,
    );
    if (error != null || ended == null) {
      _emitFailure(error ?? _loadFailedMessage);
      return false;
    }
    // Respons API sudah mengonfirmasi periode tertutup; simpan hasilnya ke
    // state sebelum reload supaya kegagalan jaringan berikutnya tidak
    // menahan pengguna di layar Haid Pause.
    emit(
      state.copyWith(
        periods: [
          for (final period in state.periods)
            if (period.id == ended!.period.id) ended!.period else period,
        ],
        status: HaidStatus.loading,
        errorMessage: null,
      ),
    );
    if (endedEarly) {
      await _notificationCenter.endedEarly(language: language);
    }
    if (isClosed || generation != _generation) return false;
    return _reloadAfterMutation();
  }

  /// Mengubah rentang satu siklus lewat API lalu memuat ulang data.
  Future<bool> updateCycle(
    HaidPeriod cycle, {
    required DateTime start,
    required DateTime end,
  }) async {
    if (!state.enabled || cycle.id.isEmpty) {
      _emitFailure(_loadFailedMessage);
      return false;
    }
    final generation = ++_generation;
    emit(state.copyWith(status: HaidStatus.loading, errorMessage: null));
    final result = await _updatePeriod(
      UpdateHaidPeriodParams(
        id: cycle.id,
        startedOn: _dateOnly(start),
        endedOn: _dateOnly(end),
      ),
    );
    if (isClosed || generation != _generation) return false;
    String? error;
    result.fold((failure) => error = _failureMessage(failure.message), (_) {});
    if (error != null) {
      _emitFailure(error!);
      return false;
    }
    return _reloadAfterMutation();
  }

  /// Menghapus satu siklus lewat API lalu memuat ulang data.
  Future<bool> deleteCycle(HaidPeriod cycle) async {
    if (!state.enabled || cycle.id.isEmpty) {
      _emitFailure(_loadFailedMessage);
      return false;
    }
    final generation = ++_generation;
    emit(state.copyWith(status: HaidStatus.loading, errorMessage: null));
    final result = await _deletePeriod(DeleteHaidPeriodParams(id: cycle.id));
    if (isClosed || generation != _generation) return false;
    String? error;
    result.fold((failure) => error = _failureMessage(failure.message), (_) {});
    if (error != null) {
      _emitFailure(error!);
      return false;
    }
    return _reloadAfterMutation();
  }

  /// Menyimpan satu periode selesai dari langkah onboarding perempuan ke API.
  ///
  /// Panjang siklus tidak dikirim karena server menghitungnya dari minimal dua
  /// siklus selesai; nilai itu hanya dipertahankan di signature untuk pemanggil
  /// onboarding yang sudah ada.
  Future<bool> configureFromOnboarding({
    required int periodDays,
    required int cycleDays,
    required DateTime lastStart,
  }) async {
    final today = _dateOnly(DateTime.now());
    final rawStart = _dateOnly(lastStart);
    final start = rawStart.isAfter(today) ? today : rawStart;
    final candidate = start.add(Duration(days: periodDays.clamp(3, 10) - 1));
    final end = candidate.isAfter(today) ? today : candidate;
    final generation = ++_generation;
    emit(
      state.copyWith(
        enabled: true,
        periodLengthDays: periodDays.clamp(3, 10),
        status: HaidStatus.loading,
        errorMessage: null,
      ),
    );
    final result = await _createPeriod(
      CreateHaidPeriodParams(startedOn: start, endedOn: end),
    );
    if (isClosed || generation != _generation) return false;
    String? error;
    result.fold((failure) => error = _failureMessage(failure.message), (_) {});
    if (error != null) {
      _emitFailure(error!);
      return false;
    }
    return _reloadAfterMutation();
  }

  /// Mengaktifkan tracker di server dan mencatat periode awal bila tanggal
  /// dipilih, lalu memuat ulang data tracker.
  Future<bool> activateTracker({
    required int periodDays,
    required int cycleDays,
    DateTime? lastStart,
  }) async {
    final generation = ++_generation;
    emit(state.copyWith(status: HaidStatus.loading, errorMessage: null));
    final result = await _activateTracker(
      ActivateHaidTrackerParams(
        periodDays: periodDays,
        cycleDays: cycleDays,
        lastStart: lastStart,
      ),
    );
    if (isClosed || generation != _generation) return false;
    String? error;
    result.fold((failure) => error = _failureMessage(failure.message), (_) {});
    if (error != null) {
      _emitFailure(error!);
      return false;
    }
    emit(
      state.copyWith(
        enabled: true,
        periodLengthDays: periodDays.clamp(3, 10),
        errorMessage: null,
      ),
    );
    return _reloadAfterMutation();
  }

  /// Menyinkronkan preferensi tracker dari `GET/PATCH /settings`.
  void applySettings({
    required bool enabled,
    required bool quranNoticeEnabled,
    int? periodLengthDays,
  }) {
    final nextLength = periodLengthDays == null
        ? state.periodLengthDays
        : periodLengthDays.clamp(3, 10);
    if (!enabled) {
      // Non-perempuan / tracker nonaktif: buang seluruh riwayat haid dari
      // state agar tidak terbawa setelah ganti akun atau mematikan tracker.
      _generation++;
      if (!isClosed) {
        emit(
          HaidState(
            quranNoticeEnabled: quranNoticeEnabled,
            periodLengthDays: nextLength,
          ),
        );
      }
      return;
    }
    if (state.enabled == enabled &&
        state.quranNoticeEnabled == quranNoticeEnabled &&
        state.periodLengthDays == nextLength) {
      return;
    }
    emit(
      state.copyWith(
        enabled: enabled,
        quranNoticeEnabled: quranNoticeEnabled,
        periodLengthDays: nextLength,
      ),
    );
  }

  /// Sakelar pengingat siklus hanya hidup di memori sesi ini.
  void setRemindersEnabled(bool value) {
    if (state.remindersEnabled == value) return;
    emit(state.copyWith(remindersEnabled: value));
  }

  /// Pemberitahuan bacaan mengikuti preferensi settings; perubahan dari sheet
  /// berlaku untuk sesi ini sampai settings server dimuat ulang.
  void setQuranNoticeEnabled(bool value) {
    if (state.quranNoticeEnabled == value) return;
    emit(state.copyWith(quranNoticeEnabled: value));
  }

  /// Jawaban "belum" pada prompt beranda untuk hari ini.
  void dismissPrompt() {
    emit(state.copyWith(promptDismissedOn: _dateKey(DateTime.now())));
  }

  /// Mengosongkan state memori saat logout.
  void reset() {
    _generation++;
    if (isClosed) return;
    emit(const HaidState());
  }

  Future<bool> _reloadAfterMutation() async {
    await load();
    return !isClosed && state.status == HaidStatus.ready;
  }

  void _emitFailure(String message) {
    if (isClosed) return;
    emit(state.copyWith(status: HaidStatus.failure, errorMessage: message));
  }

  String _failureMessage(String message) =>
      message.isEmpty ? _loadFailedMessage : message;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
