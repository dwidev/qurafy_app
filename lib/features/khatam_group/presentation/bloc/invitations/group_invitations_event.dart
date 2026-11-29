import 'dart:async';

import 'package:equatable/equatable.dart';

/// Event permukaan undangan pending (`docs/api-contract.md` §3.20.19).
abstract class GroupInvitationsEvent extends Equatable {
  const GroupInvitationsEvent();

  @override
  List<Object?> get props => [];
}

/// Muat daftar undangan pending.
class LoadInvitations extends GroupInvitationsEvent {
  const LoadInvitations();
}

/// Muat ulang daftar undangan pending.
class RefreshInvitations extends GroupInvitationsEvent {
  final Completer<void>? completer;

  const RefreshInvitations({this.completer});
}

/// Terima undangan grup tertentu.
class AcceptInvitation extends GroupInvitationsEvent {
  final String groupId;

  const AcceptInvitation(this.groupId);

  @override
  List<Object?> get props => [groupId];
}

/// Tolak undangan grup tertentu.
class RejectInvitation extends GroupInvitationsEvent {
  final String groupId;

  const RejectInvitation(this.groupId);

  @override
  List<Object?> get props => [groupId];
}

/// Bersihkan pesan sekali-pakai (snackbar).
class ClearInvitationsMessage extends GroupInvitationsEvent {
  const ClearInvitationsMessage();
}
