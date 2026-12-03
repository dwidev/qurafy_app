export 'group_invitations_event.dart';
export 'group_invitations_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/group_invitation_use_cases.dart';
import 'group_invitations_event.dart';
import 'group_invitations_state.dart';
import '../../l10n/khatam_group_labels.dart';

/// BLoC permukaan undangan pending (§3.20.19) — diundang, lalu Terima/Tolak.
///
/// Undangan yang diterima menghilang dari daftar dan memunculkan grup lewat
/// [GroupInvitationsState.acceptedGroup]; UI memakai sinyal itu untuk menyegarkan
/// `MyGroupBloc`. Undangan yang ditolak cukup dihapus dari daftar.
@injectable
class GroupInvitationsBloc
    extends Bloc<GroupInvitationsEvent, GroupInvitationsState> {
  final GetMyInvitationsUseCase _getMyInvitations;
  final AcceptGroupInvitationUseCase _acceptInvitation;
  final RejectGroupInvitationUseCase _rejectInvitation;

  GroupInvitationsBloc(
    this._getMyInvitations,
    this._acceptInvitation,
    this._rejectInvitation,
  ) : super(const GroupInvitationsState()) {
    on<LoadInvitations>(_onLoad);
    on<RefreshInvitations>(_onRefresh);
    on<AcceptInvitation>(_onAccept);
    on<RejectInvitation>(_onReject);
    on<ClearInvitationsMessage>(_onClearMessage);
  }

  Future<void> _onLoad(
    LoadInvitations event,
    Emitter<GroupInvitationsState> emit,
  ) async {
    emit(
      state.copyWith(status: GroupInvitationsStatus.loading, clearError: true),
    );
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    RefreshInvitations event,
    Emitter<GroupInvitationsState> emit,
  ) async {
    try {
      await _fetch(emit);
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _fetch(Emitter<GroupInvitationsState> emit) async {
    final result = await _getMyInvitations(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: GroupInvitationsStatus.error,
          errorMessage: _messageForFailure(failure.code, failure.message),
        ),
      ),
      (invitations) => emit(
        state.copyWith(
          status: GroupInvitationsStatus.loaded,
          invitations: invitations,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onAccept(
    AcceptInvitation event,
    Emitter<GroupInvitationsState> emit,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await _acceptInvitation(event.groupId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isActionInProgress: false,
          errorMessage: _messageForFailure(failure.code, failure.message),
        ),
      ),
      (group) => emit(
        state.copyWith(
          isActionInProgress: false,
          invitations: state.invitations
              .where((i) => i.groupId != event.groupId)
              .toList(),
          acceptedGroup: group,
          message: KhatamGroupMessage.invitationAccepted,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onReject(
    RejectInvitation event,
    Emitter<GroupInvitationsState> emit,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await _rejectInvitation(event.groupId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          isActionInProgress: false,
          errorMessage: _messageForFailure(failure.code, failure.message),
        ),
      ),
      (_) => emit(
        state.copyWith(
          isActionInProgress: false,
          invitations: state.invitations
              .where((i) => i.groupId != event.groupId)
              .toList(),
          message: KhatamGroupMessage.invitationRejected,
          clearError: true,
        ),
      ),
    );
  }

  void _onClearMessage(
    ClearInvitationsMessage event,
    Emitter<GroupInvitationsState> emit,
  ) {
    if (state.message != null) {
      emit(state.copyWith(clearMessage: true));
    }
  }

  /// Memetakan kode error undangan ke kunci copy layar (§3.20.18).
  String _messageForFailure(String? code, String fallback) {
    switch (code) {
      case 'GROUP_FULL':
        return KhatamGroupMessage.groupFull;
      case 'ALREADY_IN_ACTIVE_GROUP':
        return KhatamGroupMessage.alreadyInActiveGroup;
      case 'INVITATION_NOT_FOUND':
        return KhatamGroupMessage.invitationNotFound;
      case 'NETWORK_ERROR':
        return KhatamGroupMessage.networkError;
      case 'CACHE_ERROR' || 'VALIDATION_ERROR' || 'UNEXPECTED_ERROR':
        return KhatamGroupMessage.errorGeneric;
      default:
        return fallback.trim().isEmpty
            ? KhatamGroupMessage.errorGeneric
            : fallback;
    }
  }
}
