import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';

import '../bloc/group_detail/group_detail_bloc.dart';
import '../bloc/manage_invite/manage_invite_bloc.dart';
import '../widgets/group_lobby_view.dart' show GroupInviteHero;

/// Kelola undangan (host) — `docs` §9.
///
/// Dipakai saat grup **sudah berjalan** (gerbangnya dari Pengaturan host, bukan
/// ruang tunggu). Susunannya mengikuti kartu undangan di ruang tunggu host —
/// QR, kode, dan tautan — tapi tanpa tombol "Mulai grup". Tempat tombol itu
/// digantikan **"Stop undangan"**: menutup penerimaan anggota baru sementara
/// grup tetap berjalan.
///
/// Nama grup dibaca dari [GroupDetailBloc]; kode/tautan & status undangan dari
/// [ManageInviteBloc].
class KhatamGroupManageInvitePage extends StatelessWidget {
  final String groupId;

  const KhatamGroupManageInvitePage({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              GetIt.I<GroupDetailBloc>(param1: groupId)
                ..add(const LoadGroupDetail()),
        ),
        BlocProvider(
          create: (_) =>
              GetIt.I<ManageInviteBloc>(param1: groupId)
                ..add(const LoadInvite()),
        ),
      ],
      child: const _ManageInviteView(),
    );
  }
}

class _ManageInviteView extends StatelessWidget {
  const _ManageInviteView();

  Future<void> _stopInvite(BuildContext context) async {
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: 'Stop undangan',
      message:
          'Anggota baru tak akan bisa bergabung lagi lewat QR, tautan, atau '
          'kode ini. Grup tetap berjalan seperti biasa.',
      confirmLabel: 'Stop undangan',
      cancelLabel: 'Batal',
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    context.read<ManageInviteBloc>().add(const CloseInvite());
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Undangan ditutup.')));
  }

  Future<void> _reopenInvite(BuildContext context) async {
    context.read<ManageInviteBloc>().add(const ReopenInviteEvent());
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Undangan dibuka lagi.')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Undang anggota',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<GroupDetailBloc, GroupDetailState>(
        builder: (context, detailState) {
          final group = detailState.group;
          if (group == null) return const SizedBox.shrink();

          return BlocBuilder<ManageInviteBloc, ManageInviteState>(
            builder: (context, inviteState) {
              final invite = inviteState.invite;
              final isClosed = inviteState.isClosed;
              final isActive = inviteState.isInviteActive;

              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  QurafySpacing.space4,
                  QurafySpacing.space2,
                  QurafySpacing.space4,
                  QurafySpacing.space8,
                ),
                children: [
                  Text(
                    !isActive
                        ? (isClosed
                              ? 'Undangan untuk "${group.name}" sudah ditutup.'
                              : 'Undangan untuk "${group.name}" sudah tak berlaku.')
                        : 'Bagikan QR, tautan, atau kode agar orang lain bisa '
                              'bergabung ke "${group.name}".',
                    style: typography.body.copyWith(
                      color: colors.muted,
                      fontSize: 14.0,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space6),

                  // Kartu undangan yang sama seperti di ruang tunggu host.
                  GroupInviteHero(
                    group: group,
                    inviteClosed: isClosed,
                    inviteActive: isActive,
                    code: invite?.code,
                    link: invite?.inviteLink,
                  ),
                  const SizedBox(height: QurafySpacing.space6),

                  if (isClosed)
                    QfButton(
                      onPressed: () => _reopenInvite(context),
                      variant: QfButtonVariant.secondary,
                      size: QfButtonSize.lg,
                      icon: LucideIcons.refreshCw,
                      label: 'Buka undangan lagi',
                    )
                  else
                    QfButton(
                      onPressed: () => _stopInvite(context),
                      variant: QfButtonVariant.destructive,
                      size: QfButtonSize.lg,
                      icon: LucideIcons.ban,
                      label: 'Stop undangan',
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
