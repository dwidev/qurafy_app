import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_archive_summary.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/usecases/group_history_use_cases.dart';

/// Event layar Riwayat grup (daftar).
abstract class GroupHistoryEvent extends Equatable {
  const GroupHistoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadGroupHistory extends GroupHistoryEvent {
  const LoadGroupHistory();
}

class RefreshGroupHistory extends GroupHistoryEvent {
  const RefreshGroupHistory();
}

/// Keadaan layar Riwayat grup.
class GroupHistoryState extends Equatable {
  final bool isLoading;
  final List<KhatamGroupArchiveSummary> summaries;
  final String? error;
  final String? errorCode;

  const GroupHistoryState({
    this.isLoading = true,
    this.summaries = const [],
    this.error,
    this.errorCode,
  });

  GroupHistoryState copyWith({
    bool? isLoading,
    List<KhatamGroupArchiveSummary>? summaries,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return GroupHistoryState(
      isLoading: isLoading ?? this.isLoading,
      summaries: summaries ?? this.summaries,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [isLoading, summaries, error, errorCode];
}

/// BLoC Riwayat grup (daftar).
@injectable
class GroupHistoryBloc extends Bloc<GroupHistoryEvent, GroupHistoryState> {
  final GetGroupHistoryUseCase _getHistory;

  GroupHistoryBloc(this._getHistory) : super(const GroupHistoryState()) {
    on<LoadGroupHistory>(_onLoad);
    on<RefreshGroupHistory>(_onRefresh);
  }

  Future<void> _onLoad(
    LoadGroupHistory event,
    Emitter<GroupHistoryState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    RefreshGroupHistory event,
    Emitter<GroupHistoryState> emit,
  ) async {
    await _fetch(emit);
  }

  Future<void> _fetch(Emitter<GroupHistoryState> emit) async {
    final result = await _getHistory(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoading: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (summaries) => emit(
        state.copyWith(
          isLoading: false,
          summaries: summaries,
          clearError: true,
        ),
      ),
    );
  }
}

/// ───────────────────────── Detail riwayat grup ─────────────────────────

abstract class GroupHistoryDetailEvent extends Equatable {
  const GroupHistoryDetailEvent();

  @override
  List<Object?> get props => [];
}

class LoadGroupHistoryDetail extends GroupHistoryDetailEvent {
  const LoadGroupHistoryDetail();
}

/// Keadaan layar Detail riwayat grup.
class GroupHistoryDetailState extends Equatable {
  final bool isLoading;
  final KhatamGroup? group;
  final List<KhatamGroupMember> members;
  final KhatamGroupArchiveSummary? summary;
  final String? error;
  final String? errorCode;

  const GroupHistoryDetailState({
    this.isLoading = true,
    this.group,
    this.members = const [],
    this.summary,
    this.error,
    this.errorCode,
  });

  GroupHistoryDetailState copyWith({
    bool? isLoading,
    KhatamGroup? group,
    List<KhatamGroupMember>? members,
    KhatamGroupArchiveSummary? summary,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return GroupHistoryDetailState(
      isLoading: isLoading ?? this.isLoading,
      group: group ?? this.group,
      members: members ?? this.members,
      summary: summary ?? this.summary,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    group,
    members,
    summary,
    error,
    errorCode,
  ];
}

/// BLoC Detail riwayat grup.
@injectable
class GroupHistoryDetailBloc
    extends Bloc<GroupHistoryDetailEvent, GroupHistoryDetailState> {
  final String groupId;
  final GetGroupHistoryDetailUseCase _getHistoryDetail;

  GroupHistoryDetailBloc(@factoryParam String param1, this._getHistoryDetail)
    : groupId = param1,
      super(const GroupHistoryDetailState()) {
    on<LoadGroupHistoryDetail>(_onLoad);
  }

  Future<void> _onLoad(
    LoadGroupHistoryDetail event,
    Emitter<GroupHistoryDetailState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _getHistoryDetail(groupId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoading: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (detail) => emit(
        state.copyWith(
          isLoading: false,
          group: detail.group,
          members: detail.members,
          summary: detail.summary,
          clearError: true,
        ),
      ),
    );
  }
}
