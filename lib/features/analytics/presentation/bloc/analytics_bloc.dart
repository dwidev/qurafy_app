import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/analytics_data.dart';
import '../../domain/usecases/get_analytics_use_case.dart';
import 'analytics_event.dart';
import 'analytics_state.dart';

/// BLoC statistik personal dengan **in-memory cache per parameter**.
///
/// Pindah tab atau geser pekan/bulan/tahun menghasilkan [GetAnalyticsParams]
/// berbeda. Bila params itu sudah pernah dimuat, data langsung di-emit dari
/// cache tanpa hit API — persis seperti calendar bloc.
///
/// Pull-to-refresh ([RefreshAnalyticsEvent]) menghapus **seluruh** cache lalu
/// memuat ulang params yang sedang tampil, sehingga pengguna selalu mendapat
/// data segar saat menarik ke bawah.
@injectable
class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final GetAnalyticsUseCase _getAnalytics;

  final Map<GetAnalyticsParams, AnalyticsData> _cache = {};

  AnalyticsBloc(this._getAnalytics) : super(const AnalyticsInitial()) {
    on<LoadAnalyticsEvent>(_onLoadAnalytics);
    on<RefreshAnalyticsEvent>(_onRefreshAnalytics);
  }

  Future<void> _onLoadAnalytics(
    LoadAnalyticsEvent event,
    Emitter<AnalyticsState> emit,
  ) async {
    final params = _paramsFrom(event);

    final cached = _cache[params];
    if (cached != null) {
      emit(AnalyticsLoaded(data: cached));
      return;
    }

    final hasData = state is AnalyticsLoaded;
    if (!hasData) {
      emit(const AnalyticsLoading());
    }

    final result = await _getAnalytics(params);

    result.fold(
      (failure) {
        if (!hasData) emit(AnalyticsFailure(failure.message));
      },
      (data) {
        _cache[params] = data;
        emit(AnalyticsLoaded(data: data));
      },
    );
  }

  Future<void> _onRefreshAnalytics(
    RefreshAnalyticsEvent event,
    Emitter<AnalyticsState> emit,
  ) async {
    _cache.clear();

    final current = state;
    if (current is AnalyticsLoaded) {
      emit(current.copyWith(isRefreshing: true));
    }

    final params = _paramsFrom(event);
    final result = await _getAnalytics(params);

    result.fold(
      (failure) {
        if (current is! AnalyticsLoaded) {
          emit(AnalyticsFailure(failure.message));
        } else {
          emit(current.copyWith(isRefreshing: false));
        }
      },
      (data) {
        _cache[params] = data;
        emit(AnalyticsLoaded(data: data, isRefreshing: false));
      },
    );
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
