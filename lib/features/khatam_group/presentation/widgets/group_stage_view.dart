import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/khatam_group.dart';
import '../cubit/group_detail/group_detail_cubit.dart';
import '../cubit/group_detail/group_detail_state.dart';
import 'group_detail_view.dart';
import 'group_lobby_view.dart';

/// Pemilih tahap grup: **ruang tunggu** atau **detail aktif**.
///
/// Satu grup melewati dua tahap. Selama `group.isStarted` masih `false`, yang
/// tampil adalah [GroupLobbyView] (undangan + anggota + tombol Start host).
/// Begitu host menekan Start — atau grup memang sudah berjalan saat dimuat —
/// layar langsung berganti ke [GroupDetailView].
///
/// Satu [GroupDetailCubit] dipakai bersama supaya perpindahan tahap instan dan
/// tidak ada pemuatan ulang. Dipakai oleh tab "Bareng" dan rute detail.
class KhatamGroupStage extends StatelessWidget {
  final String groupId;

  /// Grup yang sudah dipegang pemanggil. Wajib diisi saat grup belum ada di
  /// data contoh (mis. grup yang baru saja dibuat), agar tahap yang benar yang
  /// tampil — bukan hasil pencarian `groupId` yang jatuh ke contoh.
  final KhatamGroup? group;

  /// Diteruskan ke [GroupDetailView] saat pengguna keluar grup.
  final VoidCallback? onLeaveGroup;

  /// Tombol opsional di kiri judul (mis. "kembali" pada rute tautan langsung).
  final Widget? headerLeading;

  const KhatamGroupStage({
    super.key,
    required this.groupId,
    this.group,
    this.onLeaveGroup,
    this.headerLeading,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GroupDetailCubit(groupId, seed: group)..load(),
      child: BlocBuilder<GroupDetailCubit, GroupDetailState>(
        builder: (context, state) {
          final current = state.group;
          final isWaiting = current != null && !current.isStarted;

          if (isWaiting) {
            return GroupLobbyView(headerLeading: headerLeading);
          }
          return GroupDetailView(
            groupId: groupId,
            provideCubit: false,
            onLeaveGroup: onLeaveGroup,
            headerLeading: headerLeading,
          );
        },
      ),
    );
  }
}
