import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/get_analytics_use_case.dart';
import '../../domain/usecases/refresh_analytics_use_case.dart';
import 'analytics_event.dart';
import 'analytics_state.dart';

/// BLoC statistik personal.
///
/// Cache per parameter hidup di `AnalyticsRepositoryImpl` (in-memory, TTL 5
/// menit), jadi pindah tab atau geser pekan/bulan/tahun yang pernah dimuat
/// tidak hit API lagi. Pull-to-refresh ([RefreshAnalyticsEvent]) memakai
/// usecase yang melewati cache untuk parameter yang sedang tampil.
@injectable
class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final GetAnalyticsUseCase _getAnalytics;
  final RefreshAnalyticsUseCase _refreshAnalytics;

  AnalyticsBloc(this._getAnalytics, this._refreshAnalytics)
    : super(const AnalyticsInitial()) {
    on<LoadAnalyticsEvent>(_onLoadAnalytics);
    on<RefreshAnalyticsEvent>(_onRefreshAnalytics);
  }

  Future<void> _onLoadAnalytics(
    LoadAnalyticsEvent event,
    Emitter<AnalyticsState> emit,
  ) async {
    final hasData = state is AnalyticsLoaded;
    if (!hasData) {
      emit(const AnalyticsLoading());
    }

    final result = await _getAnalytics(_paramsFrom(event));
    if (isClosed) return;

    result.fold((failure) {
      if (!hasData) emit(AnalyticsFailure(failure.message));
    }, (data) => emit(AnalyticsLoaded(data: data)));
  }

  Future<void> _onRefreshAnalytics(
    RefreshAnalyticsEvent event,
    Emitter<AnalyticsState> emit,
  ) async {
    final current = state;
    if (current is AnalyticsLoaded) {
      emit(current.copyWith(isRefreshing: true));
    }

    final result = await _refreshAnalytics(_paramsFrom(event));
    if (isClosed) return;

    result.fold((failure) {
      if (current is! AnalyticsLoaded) {
        emit(AnalyticsFailure(failure.message));
      } else {
        emit(current.copyWith(isRefreshing: false));
      }
    }, (data) => emit(AnalyticsLoaded(data: data, isRefreshing: false)));
  }

  static GetAnalyticsParams _paramsFrom(AnalyticsEvent event) {
    if (event is LoadAnalyticsEvent) {
      return GetAnalyticsParams(
        month: event.month,
        year: event.year,
        weekOffset: event.weekOffset,
        days: event.days,
        recentLimit: event.recentLimit,
        period: event.period,
      );
    }
    final e = event as RefreshAnalyticsEvent;
    return GetAnalyticsParams(
      month: e.month,
      year: e.year,
      weekOffset: e.weekOffset,
      days: e.days,
      recentLimit: e.recentLimit,
      period: e.period,
    );
  }
}
