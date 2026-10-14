import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../domain/entities/group_invite.dart';
import '../../../domain/usecases/group_invite_use_cases.dart';

/// Event layar Kelola undangan.
abstract class ManageInviteEvent extends Equatable {
  const ManageInviteEvent();

  @override
  List<Object?> get props => [];
}

class LoadInvite extends ManageInviteEvent {
  const LoadInvite();
}

class CloseInvite extends ManageInviteEvent {
  const CloseInvite();
}

class ReopenInviteEvent extends ManageInviteEvent {
  const ReopenInviteEvent();
}

/// Keadaan layar Kelola undangan.
class ManageInviteState extends Equatable {
  final bool isLoading;
  final GroupInvite? invite;
  final bool isActionInProgress;
  final String? error;
  final String? errorCode;

  const ManageInviteState({
    this.isLoading = true,
    this.invite,
    this.isActionInProgress = false,
    this.error,
    this.errorCode,
  });

  /// Host menekan "Stop undangan" — grup tetap jalan, hanya penerimaan anggota
  /// yang ditutup.
  bool get isClosed => invite?.isClosed ?? false;

  /// Undangan benar-benar bisa dipakai join (otoritas dari server `isActive`,
  /// §3.20.7). Inilah satu-satunya gerbang untuk tombol share/QR/kode —
  /// memperhitungkan `isClosed`, window 7 hari, **dan** status grup.
  ///
  /// Selama `invite` belum termuat, dianggap **tidak aktif** supaya tombol
  /// share tidak sempat menyala sebelum status sebenarnya diketahui.
  bool get isInviteActive => invite?.isActive ?? false;

  ManageInviteState copyWith({
    bool? isLoading,
    GroupInvite? invite,
    bool? isActionInProgress,
    String? error,
    String? errorCode,
    bool clearError = false,
  }) {
    return ManageInviteState(
      isLoading: isLoading ?? this.isLoading,
      invite: invite ?? this.invite,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    invite,
    isActionInProgress,
    error,
    errorCode,
  ];
}

/// BLoC Kelola undangan (host).
@injectable
class ManageInviteBloc extends Bloc<ManageInviteEvent, ManageInviteState> {
  final String groupId;
  final GetGroupInviteUseCase _getInvite;
  final CloseGroupInviteUseCase _closeInvite;
  final ReopenGroupInviteUseCase _reopenInvite;

  ManageInviteBloc(
    @factoryParam String param1,
    this._getInvite,
    this._closeInvite,
    this._reopenInvite,
  ) : groupId = param1,
      super(const ManageInviteState()) {
    on<LoadInvite>(_onLoad);
    on<CloseInvite>(_onClose);
    on<ReopenInviteEvent>(_onReopen);
  }

  Future<void> _onLoad(
    LoadInvite event,
    Emitter<ManageInviteState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _getInvite(groupId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoading: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (invite) => emit(
        state.copyWith(isLoading: false, invite: invite, clearError: true),
      ),
    );
  }

  Future<void> _onClose(
    CloseInvite event,
    Emitter<ManageInviteState> emit,
  ) async {
    await _mutate(emit, () => _closeInvite(groupId));
  }

  Future<void> _onReopen(
    ReopenInviteEvent event,
    Emitter<ManageInviteState> emit,
  ) async {
    await _mutate(emit, () => _reopenInvite(groupId));
  }

  Future<void> _mutate(
    Emitter<ManageInviteState> emit,
    Future<Either<Failure, GroupInvite>> Function() action,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await action();
    result.fold(
      (failure) => emit(
        state.copyWith(
          isActionInProgress: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (invite) => emit(
        state.copyWith(
          isActionInProgress: false,
          invite: invite,
          clearError: true,
        ),
      ),
    );
  }
}
