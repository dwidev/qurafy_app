import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/khatam_group_analytics.dart';
import '../../../domain/usecases/get_member_relay_analytics_use_case.dart';

/// Event layar rincian bacaan satu anggota.
abstract class GroupMemberAnalyticsEvent extends Equatable {
  const GroupMemberAnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadMemberAnalytics extends GroupMemberAnalyticsEvent {
  const LoadMemberAnalytics();
}

/// Keadaan layar rincian bacaan satu anggota.
class GroupMemberAnalyticsState extends Equatable {
  final bool isLoading;
  final KhatamMemberRelayAnalytics? analytics;
  final String? error;
  final String? errorCode;

  const GroupMemberAnalyticsState({
    this.isLoading = true,
    this.analytics,
    this.error,
    this.errorCode,
  });

  GroupMemberAnalyticsState copyWith({
    bool? isLoading,
    KhatamMemberRelayAnalytics? analytics,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return GroupMemberAnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      analytics: analytics ?? this.analytics,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [isLoading, analytics, error, errorCode];
}

/// BLoC rincian bacaan satu anggota (§3.20.14).
@injectable
class GroupMemberAnalyticsBloc
    extends Bloc<GroupMemberAnalyticsEvent, GroupMemberAnalyticsState> {
  final String groupId;
  final String userId;
  final GetMemberRelayAnalyticsUseCase _getMemberAnalytics;

  GroupMemberAnalyticsBloc(
    @factoryParam GroupMemberAnalyticsParams param,
    this._getMemberAnalytics,
  ) : groupId = param.groupId,
      userId = param.userId,
      super(const GroupMemberAnalyticsState()) {
    on<LoadMemberAnalytics>(_onLoad);
  }

  Future<void> _onLoad(
    LoadMemberAnalytics event,
    Emitter<GroupMemberAnalyticsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _getMemberAnalytics(
      GetMemberRelayAnalyticsParams(groupId: groupId, userId: userId),
    );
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

/// Parameter `@factoryParam` untuk [GroupMemberAnalyticsBloc].
class GroupMemberAnalyticsParams extends Equatable {
  final String groupId;
  final String userId;

  const GroupMemberAnalyticsParams({
    required this.groupId,
    required this.userId,
  });

  @override
  List<Object?> get props => [groupId, userId];
}
