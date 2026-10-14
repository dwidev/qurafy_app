import 'package:equatable/equatable.dart';

import '../../../domain/entities/group_invitation.dart';
import '../../../domain/entities/khatam_group.dart';

/// Status permukaan undangan pending.
enum GroupInvitationsStatus { initial, loading, loaded, error }

/// State permukaan undangan pending (`docs/api-contract.md` §3.20.19).
class GroupInvitationsState extends Equatable {
  final GroupInvitationsStatus status;

  /// Undangan pending yang belum kedaluwarsa.
  final List<GroupInvitation> invitations;

  /// Apakah aksi terima/tolak sedang berjalan.
  final bool isActionInProgress;

  /// Pesan sekali-pakai (mis. "Undangan diterima.").
  final String? message;

  /// Pesan kesalahan yang dipetakan untuk ditampilkan.
  final String? errorMessage;

  /// Grup yang baru diterima — dipakai UI untuk menyegarkan tab "Bareng".
  final KhatamGroup? acceptedGroup;

  const GroupInvitationsState({
    this.status = GroupInvitationsStatus.initial,
    this.invitations = const [],
    this.isActionInProgress = false,
    this.message,
    this.errorMessage,
    this.acceptedGroup,
  });

  GroupInvitationsState copyWith({
    GroupInvitationsStatus? status,
    List<GroupInvitation>? invitations,
    bool? isActionInProgress,
    String? message,
    String? errorMessage,
    KhatamGroup? acceptedGroup,
    bool clearMessage = false,
    bool clearError = false,
  }) {
    return GroupInvitationsState(
      status: status ?? this.status,
      invitations: invitations ?? this.invitations,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      message: clearMessage ? null : (message ?? this.message),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      acceptedGroup: acceptedGroup ?? this.acceptedGroup,
    );
  }

  @override
  List<Object?> get props => [
    status,
    invitations,
    isActionInProgress,
    message,
    errorMessage,
    acceptedGroup,
  ];
}
