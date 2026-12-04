import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/group_session_created_result.dart';
import '../../../domain/entities/khatam_group_analytics.dart';
import '../../../domain/usecases/get_group_analytics_use_case.dart';
import '../../../domain/usecases/watch_group_session_created_use_case.dart';

/// Event layar Analitik grup.
abstract class GroupAnalyticsEvent extends Equatable {
  const GroupAnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadGroupAnalytics extends GroupAnalyticsEvent {
  /// Bulan kalender yang diminta pada pemuatan pertama, atau `null` = ikuti
  /// bulan yang sudah ada / bulan berjalan.
  final int? month;
  final int? year;

  const LoadGroupAnalytics({this.month, this.year});

  @override
  List<Object?> get props => [month, year];
}

class RefreshGroupAnalytics extends GroupAnalyticsEvent {
  const RefreshGroupAnalytics();
}

/// Pindah pekan pada kartu aktivitas mingguan (§3.20.14 `?weekStart=`).
///
/// [weekStart] adalah Senin pekan yang diminta; server tetap men-clamp ke
/// rentang grup.
class ChangeAnalyticsWeek extends GroupAnalyticsEvent {
  final DateTime weekStart;

  const ChangeAnalyticsWeek(this.weekStart);

  @override
  List<Object?> get props => [weekStart];
}

/// Pindah bulan pada kalender konsistensi (§3.20.14 `?month=&year=`).
///
/// [month] 1–12, [year] 4 digit. Memuat ulang analitik dengan bulan itu.
class ChangeAnalyticsMonth extends GroupAnalyticsEvent {
  final int month;
  final int year;

  const ChangeAnalyticsMonth({required this.month, required this.year});

  @override
  List<Object?> get props => [month, year];
}

/// Keadaan layar Analitik grup.
class GroupAnalyticsState extends Equatable {
  final bool isLoading;

  /// Sedang memuat ulang **hanya** kalender konsistensi (ganti bulan).
  ///
  /// Terpisah dari [isLoading] supaya navigasi bulan tidak me-reload seluruh
  /// halaman — hanya kartu kalendernya yang menampilkan indikator.
  final bool isCalendarLoading;

  /// Sedang memuat ulang **hanya** kartu aktivitas mingguan (ganti pekan).
  final bool isWeeklyLoading;

  final KhatamGroupAnalytics? analytics;
  final String? error;
  final String? errorCode;

  /// Bulan kalender yang sedang dipilih (1–12), atau `null` = bulan berjalan.
  final int? month;

  /// Tahun kalender yang sedang dipilih, atau `null` = tahun berjalan.
  final int? year;

  /// Senin pekan yang dipilih (format `YYYY-MM-DD`), atau `null` = bawaan
  /// server (pekan lalu, di-clamp ke rentang grup).
  final String? weekStart;

  const GroupAnalyticsState({
    this.isLoading = true,
    this.isCalendarLoading = false,
    this.isWeeklyLoading = false,
    this.analytics,
    this.error,
    this.errorCode,
    this.month,
    this.year,
    this.weekStart,
  });

  GroupAnalyticsState copyWith({
    bool? isLoading,
    bool? isCalendarLoading,
    bool? isWeeklyLoading,
    KhatamGroupAnalytics? analytics,
    String? error,
    String? errorCode,
    int? month,
    int? year,
    String? weekStart,
    bool clearError = false,
  }) {
    return GroupAnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      isCalendarLoading: isCalendarLoading ?? this.isCalendarLoading,
      isWeeklyLoading: isWeeklyLoading ?? this.isWeeklyLoading,
      analytics: analytics ?? this.analytics,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      month: month ?? this.month,
      year: year ?? this.year,
      weekStart: weekStart ?? this.weekStart,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isCalendarLoading,
    analytics,
    error,
    errorCode,
    month,
    year,
    weekStart,
    isWeeklyLoading,
  ];
}

/// BLoC Analitik grup.
@injectable
class GroupAnalyticsBloc
    extends Bloc<GroupAnalyticsEvent, GroupAnalyticsState> {
  final String groupId;
  final GetGroupAnalyticsUseCase _getAnalytics;
  final WatchGroupSessionCreatedUseCase _watchGroupSessionCreated;

  StreamSubscription<GroupSessionCreatedResult>? _sessionCreatedSubscription;

  GroupAnalyticsBloc(
    @factoryParam String param1,
    this._getAnalytics,
    this._watchGroupSessionCreated,
  ) : groupId = param1,
      super(const GroupAnalyticsState()) {
    on<LoadGroupAnalytics>(_onLoad);
    on<RefreshGroupAnalytics>(_onRefresh);
    on<ChangeAnalyticsMonth>(_onChangeMonth);
    on<ChangeAnalyticsWeek>(_onChangeWeek);

    // Refresh analitik setiap kali sesi baca giliran baru tercatat di grup ini.
    _sessionCreatedSubscription = _watchGroupSessionCreated()
        .where((r) => r.session.groupId == groupId)
        .listen((_) => add(const LoadGroupAnalytics()));
  }

  @override
  Future<void> close() async {
    await _sessionCreatedSubscription?.cancel();
    return super.close();
  }

  Future<void> _onLoad(
    LoadGroupAnalytics event,
    Emitter<GroupAnalyticsState> emit,
  ) async {
    // `copyWith` memakai `??`, jadi reload tanpa month/year tetap di bulan
    // yang sedang dipilih; pemuatan pertama mengirim bulan hasil hitungan
    // halaman (mis. targetDate untuk grup selesai).
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        month: event.month,
        year: event.year,
      ),
    );
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    RefreshGroupAnalytics event,
    Emitter<GroupAnalyticsState> emit,
  ) async {
    await _fetch(emit);
  }

  Future<void> _onChangeMonth(
    ChangeAnalyticsMonth event,
    Emitter<GroupAnalyticsState> emit,
  ) async {
    // Navigasi bulan hanya memuat ulang kalender — sisa halaman tetap tampil.
    emit(
      state.copyWith(
        isCalendarLoading: true,
        clearError: true,
        month: event.month,
        year: event.year,
      ),
    );
    await _fetch(emit);
  }

  Future<void> _onChangeWeek(
    ChangeAnalyticsWeek event,
    Emitter<GroupAnalyticsState> emit,
  ) async {
    // Hanya kartu aktivitas mingguan yang menampilkan indikator.
    emit(
      state.copyWith(
        isWeeklyLoading: true,
        clearError: true,
        weekStart: _formatDate(event.weekStart),
      ),
    );
    await _fetch(emit);
  }

  /// Format `YYYY-MM-DD` untuk query `weekStart`.
  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _fetch(Emitter<GroupAnalyticsState> emit) async {
    final result = await _getAnalytics(
      GetGroupAnalyticsParams(
        groupId: groupId,
        month: state.month,
        year: state.year,
        weekStart: state.weekStart,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoading: false,
          isCalendarLoading: false,
          isWeeklyLoading: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (analytics) => emit(
        state.copyWith(
          isLoading: false,
          isCalendarLoading: false,
          isWeeklyLoading: false,
          analytics: analytics,
          clearError: true,
        ),
      ),
    );
  }
}
