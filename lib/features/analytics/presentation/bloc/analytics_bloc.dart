import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/get_analytics_use_case.dart';
import 'analytics_event.dart';
import 'analytics_state.dart';

@injectable
class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final GetAnalyticsUseCase _getAnalytics;

  AnalyticsBloc(this._getAnalytics) : super(const AnalyticsInitial()) {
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

    final result = await _getAnalytics(
      GetAnalyticsParams(
        month: event.month,
        year: event.year,
        weekOffset: event.weekOffset,
        days: event.days,
        recentLimit: event.recentLimit,
        period: event.period,
      ),
    );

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

    final result = await _getAnalytics(
      GetAnalyticsParams(
        month: event.month,
        year: event.year,
        weekOffset: event.weekOffset,
        days: event.days,
        recentLimit: event.recentLimit,
        period: event.period,
      ),
    );

    result.fold((failure) {
      if (current is! AnalyticsLoaded) {
        emit(AnalyticsFailure(failure.message));
      } else {
        emit(current.copyWith(isRefreshing: false));
      }
    }, (data) => emit(AnalyticsLoaded(data: data, isRefreshing: false)));
  }
}
