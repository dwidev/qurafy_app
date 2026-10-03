import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../../domain/usecases/get_analytics_use_case.dart';
import 'analytics_event.dart';
import 'analytics_state.dart';

/// Server menolak akses statistik untuk tier Free (HTTP 422 dengan kode
/// `ANALYTICS_PRO_REQUIRED`) ketika entitlement client basi — UI menutup
/// data dan menampilkan paywall alih-alih pesan error generik.
const String analyticsProRequiredCode = 'ANALYTICS_PRO_REQUIRED';

bool isAnalyticsProRequired(Failure failure) {
  return failure is ServerFailure &&
      failure.statusCode == 422 &&
      failure.code == analyticsProRequiredCode;
}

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
    emit(const AnalyticsLoading());

    final result = await _getAnalytics(
      GetAnalyticsParams(
        month: event.month,
        year: event.year,
        days: event.days,
        recentLimit: event.recentLimit,
      ),
    );

    result.fold(
      (failure) => emit(
        AnalyticsFailure(
          failure.message,
          proRequired: isAnalyticsProRequired(failure),
        ),
      ),
      (data) => emit(AnalyticsLoaded(data: data)),
    );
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
        days: event.days,
        recentLimit: event.recentLimit,
      ),
    );

    result.fold((failure) {
      if (current is! AnalyticsLoaded) {
        emit(
          AnalyticsFailure(
            failure.message,
            proRequired: isAnalyticsProRequired(failure),
          ),
        );
      } else {
        emit(current.copyWith(isRefreshing: false));
      }
    }, (data) => emit(AnalyticsLoaded(data: data, isRefreshing: false)));
  }
}
