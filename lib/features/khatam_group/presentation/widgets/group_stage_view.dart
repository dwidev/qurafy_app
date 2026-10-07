import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../domain/entities/khatam_group.dart';
import '../bloc/group_detail/group_detail_bloc.dart';
import 'group_detail_view.dart';
import 'group_lobby_view.dart';

/// Pemilih tahap grup: **ruang tunggu** atau **detail aktif**.
///
/// Satu grup melewati dua tahap. Selama `group.isStarted` masih `false`, yang
/// tampil adalah [GroupLobbyView] (undangan + anggota + tombol Start host).
/// Begitu host menekan Start — atau grup memang sudah berjalan saat dimuat —
/// layar langsung berganti ke [GroupDetailView].
///
/// Satu [GroupDetailBloc] dipakai bersama supaya perpindahan tahap instan dan
/// tidak ada pemuatan ulang. Dipakai oleh tab "Bareng" dan rute detail.
class KhatamGroupStage extends StatelessWidget {
  final String groupId;

  /// Grup yang sudah dipegang pemanggil (mis. grup yang baru saja dibuat),
  /// dipakai sebagai cadangan sebelum detail dari server tiba — agar tahap yang
  /// benar yang tampil tanpa menunggu jaringan.
  final KhatamGroup? group;

  /// Diteruskan ke [GroupDetailView] saat pengguna keluar grup.
  final VoidCallback? onLeaveGroup;

  /// Diteruskan ke [GroupDetailView] setelah host menghapus permanen grup,
  /// agar penampung (mis. tab "Bareng") kembali ke keadaan kosong.
  final VoidCallback? onGroupDeleted;

  /// Tombol opsional di kiri judul (mis. "kembali" pada rute tautan langsung).
  final Widget? headerLeading;

  const KhatamGroupStage({
    super.key,
    required this.groupId,
    this.group,
    this.onLeaveGroup,
    this.onGroupDeleted,
    this.headerLeading,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupDetailBloc>(param1: groupId)
            ..add(const LoadGroupDetail()),
      child: BlocBuilder<GroupDetailBloc, GroupDetailState>(
        builder: (context, state) {
          // Pakai grup dari server bila sudah ada, kalau tidak jatuh ke grup
          // yang dipegang pemanggil selama pemuatan berlangsung.
          final current = state.group ?? group;
          final isWaiting = current != null && !current.isStarted;

          if (isWaiting) {
            return GroupLobbyView(
              groupId: groupId,
              onGroupDeleted: onGroupDeleted,
              headerLeading: headerLeading,
            );
          }
          return GroupDetailView(
            groupId: groupId,
            provideCubit: false,
            onLeaveGroup: onLeaveGroup,
            onGroupDeleted: onGroupDeleted,
            headerLeading: headerLeading,
          );
        },
      ),
    );
  }
}
