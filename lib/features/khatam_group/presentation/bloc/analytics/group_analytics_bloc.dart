import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/khatam_group_analytics.dart';
import '../../../domain/usecases/get_group_analytics_use_case.dart';

/// Event layar Analitik grup.
abstract class GroupAnalyticsEvent extends Equatable {
  const GroupAnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadGroupAnalytics extends GroupAnalyticsEvent {
  const LoadGroupAnalytics();
}

class RefreshGroupAnalytics extends GroupAnalyticsEvent {
  const RefreshGroupAnalytics();
}

/// Keadaan layar Analitik grup.
class GroupAnalyticsState extends Equatable {
  final bool isLoading;
  final KhatamGroupAnalytics? analytics;
  final String? error;
  final String? errorCode;

  const GroupAnalyticsState({
    this.isLoading = true,
    this.analytics,
    this.error,
    this.errorCode,
  });

  GroupAnalyticsState copyWith({
    bool? isLoading,
    KhatamGroupAnalytics? analytics,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return GroupAnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      analytics: analytics ?? this.analytics,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [isLoading, analytics, error, errorCode];
}

/// BLoC Analitik grup.
@injectable
class GroupAnalyticsBloc
    extends Bloc<GroupAnalyticsEvent, GroupAnalyticsState> {
  final String groupId;
  final GetGroupAnalyticsUseCase _getAnalytics;

  GroupAnalyticsBloc(@factoryParam String param1, this._getAnalytics)
    : groupId = param1,
      super(const GroupAnalyticsState()) {
    on<LoadGroupAnalytics>(_onLoad);
    on<RefreshGroupAnalytics>(_onRefresh);
  }

  Future<void> _onLoad(
    LoadGroupAnalytics event,
    Emitter<GroupAnalyticsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    RefreshGroupAnalytics event,
    Emitter<GroupAnalyticsState> emit,
  ) async {
    await _fetch(emit);
  }

  Future<void> _fetch(Emitter<GroupAnalyticsState> emit) async {
    final result = await _getAnalytics(groupId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoading: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (analytics) => emit(
        state.copyWith(
          isLoading: false,
          analytics: analytics,
          clearError: true,
        ),
      ),
    );
  }
}
