import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/get_yearly_analytics_use_case.dart';
import 'yearly_analytics_event.dart';
import 'yearly_analytics_state.dart';

@injectable
class YearlyAnalyticsBloc
    extends Bloc<YearlyAnalyticsEvent, YearlyAnalyticsState> {
  final GetYearlyAnalyticsUseCase _getYearlyAnalytics;

  YearlyAnalyticsBloc(this._getYearlyAnalytics)
    : super(const YearlyAnalyticsInitial()) {
    on<LoadYearlyAnalyticsEvent>(_onLoadYearlyAnalytics);
  }

  Future<void> _onLoadYearlyAnalytics(
    LoadYearlyAnalyticsEvent event,
    Emitter<YearlyAnalyticsState> emit,
  ) async {
    final hasData = state is YearlyAnalyticsLoaded;
    if (!hasData) {
      emit(const YearlyAnalyticsLoading());
    }

    final result = await _getYearlyAnalytics(
      YearlyAnalyticsParams(year: event.year),
    );

    result.fold((failure) {
      if (!hasData) emit(YearlyAnalyticsFailure(failure.message));
    }, (data) => emit(YearlyAnalyticsLoaded(data: data)));
  }
}
