import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../domain/entities/group_invitation.dart';
import '../bloc/invitations/group_invitations_bloc.dart';
import 'group_mode_badge.dart';

/// Blok undangan pending di layar pembuka tab "Bareng" (§3.20.19).
///
/// Hanya ditampilkan saat pengguna **belum punya grup aktif** — penerima
/// undangan tidak bisa membuka Detail sebelum menerima, dan bila sudah punya
/// grup aktif, Terima justru ditolak `409 ALREADY_IN_ACTIVE_GROUP`. Saat daftar
/// kosong atau masih memuat, blok ini menghilang tanpa mengambil ruang.
class GroupInvitationsBlock extends StatelessWidget {
  /// Dipanggil setelah Terima berhasil, dengan grup yang baru diterima.
  final void Function(BuildContext context) onAccepted;

  const GroupInvitationsBlock({super.key, required this.onAccepted});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GroupInvitationsBloc, GroupInvitationsState>(
      listenWhen: (prev, next) =>
          next.message != null ||
          next.errorMessage != null ||
          // Hanya saat transisi terima — `acceptedGroup` menetap di state.
          (next.acceptedGroup != null && prev.acceptedGroup == null),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.message != null) {
          messenger.showSnackBar(SnackBar(content: Text(state.message!)));
          context.read<GroupInvitationsBloc>().add(
            const ClearInvitationsMessage(),
          );
        } else if (state.errorMessage != null) {
          messenger.showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        }
        if (state.acceptedGroup != null) {
          onAccepted(context);
        }
      },
      builder: (context, state) {
        final invitations = state.invitations;
        if (invitations.isEmpty) return const SizedBox.shrink();

        final colors = context.colors;
        final typography = context.typography;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'UNDANGAN UNTUKMU',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                Text(
                  '${invitations.length} undangan',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space3),
            for (var i = 0; i < invitations.length; i++) ...[
              _InvitationCard(
                invitation: invitations[i],
                busy: state.isActionInProgress,
              ),
              if (i < invitations.length - 1)
                const SizedBox(height: QurafySpacing.space3),
            ],
          ],
        );
      },
    );
  }
}

/// Kartu satu undangan pending: identitas grup, host, mode, target, dan
/// tombol **Terima / Tolak**.
class _InvitationCard extends StatelessWidget {
  final GroupInvitation invitation;

  /// Aksi sedang berjalan — kunci tombol agar tidak dobel kirim.
  final bool busy;

  const _InvitationCard({required this.invitation, required this.busy});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  invitation.groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              GroupModeBadge(mode: invitation.mode),
            ],
          ),
          const SizedBox(height: 4.0),
          Row(
            children: [
              Icon(LucideIcons.userRound, size: 13.0, color: colors.muted),
              const SizedBox(width: 5.0),
              Expanded(
                child: Text(
                  'Diundang oleh ${invitation.hostName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            children: [
              Icon(LucideIcons.calendarDays, size: 13.0, color: colors.muted),
              const SizedBox(width: 5.0),
              Text(
                'Target ${formatShortDate(invitation.targetDate)}',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              Expanded(
                child: QfButton(
                  onPressed: busy
                      ? null
                      : () => context.read<GroupInvitationsBloc>().add(
                          RejectInvitation(invitation.groupId),
                        ),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.md,
                  label: 'Tolak',
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: QfButton(
                  onPressed: busy
                      ? null
                      : () => context.read<GroupInvitationsBloc>().add(
                          AcceptInvitation(invitation.groupId),
                        ),
                  variant: QfButtonVariant.primary,
                  size: QfButtonSize.md,
                  label: 'Terima',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
