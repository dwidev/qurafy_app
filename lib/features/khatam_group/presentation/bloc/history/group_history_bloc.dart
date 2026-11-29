import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_archive_summary.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/usecases/delete_group_use_case.dart';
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
  final Completer<void>? completer;

  const RefreshGroupHistory({this.completer});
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
    try {
      await _fetch(emit);
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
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

/// Hapus permanen grup dari Detail riwayat (host-only, D13).
class DeleteHistoryGroup extends GroupHistoryDetailEvent {
  const DeleteHistoryGroup();
}

/// Keadaan layar Detail riwayat grup.
class GroupHistoryDetailState extends Equatable {
  final bool isLoading;
  final KhatamGroup? group;
  final List<KhatamGroupMember> members;
  final KhatamGroupArchiveSummary? summary;
  final String? error;
  final String? errorCode;
  final bool isDeleting;
  final bool deleted;

  const GroupHistoryDetailState({
    this.isLoading = true,
    this.group,
    this.members = const [],
    this.summary,
    this.error,
    this.errorCode,
    this.isDeleting = false,
    this.deleted = false,
  });

  GroupHistoryDetailState copyWith({
    bool? isLoading,
    KhatamGroup? group,
    List<KhatamGroupMember>? members,
    KhatamGroupArchiveSummary? summary,
    String? error,
    String? errorCode,
    bool clearError = false,
    bool? isDeleting,
    bool? deleted,
  }) {
    return GroupHistoryDetailState(
      isLoading: isLoading ?? this.isLoading,
      group: group ?? this.group,
      members: members ?? this.members,
      summary: summary ?? this.summary,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      isDeleting: isDeleting ?? this.isDeleting,
      deleted: deleted ?? this.deleted,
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
    isDeleting,
    deleted,
  ];
}

/// BLoC Detail riwayat grup.
@injectable
class GroupHistoryDetailBloc
    extends Bloc<GroupHistoryDetailEvent, GroupHistoryDetailState> {
  final String groupId;
  final GetGroupHistoryDetailUseCase _getHistoryDetail;
  final DeleteGroupUseCase _deleteGroup;

  GroupHistoryDetailBloc(
    @factoryParam String param1,
    this._getHistoryDetail,
    this._deleteGroup,
  ) : groupId = param1,
      super(const GroupHistoryDetailState()) {
    on<LoadGroupHistoryDetail>(_onLoad);
    on<DeleteHistoryGroup>(_onDelete);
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

  Future<void> _onDelete(
    DeleteHistoryGroup event,
    Emitter<GroupHistoryDetailState> emit,
  ) async {
    if (state.isDeleting) return;

    emit(state.copyWith(isDeleting: true, clearError: true));
    final result = await _deleteGroup(groupId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isDeleting: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (_) => emit(state.copyWith(isDeleting: false, deleted: true)),
    );
  }
}
