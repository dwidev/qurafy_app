import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../domain/entities/group_gone.dart';
import '../../domain/entities/khatam_group.dart';
import '../bloc/group_detail/group_detail_bloc.dart';
import '../widgets/detail/group_completion_overlay.dart';
import '../widgets/group_lobby_view.dart';
import 'detail/group_detail_view_page.dart';

/// Pemilih tahap grup: **ruang tunggu** atau **detail aktif**.
///
/// Satu grup melewati dua tahap. Selama `group.isStarted` masih `false`, yang
/// tampil adalah [GroupLobbyView] (undangan + anggota + tombol Start host).
/// Begitu host menekan Start — atau grup memang sudah berjalan saat dimuat —
/// layar langsung berganti ke [GroupDetailView].
///
/// Satu [GroupDetailBloc] dipakai bersama supaya perpindahan tahap instan dan
/// tidak ada pemuatan ulang. Dipakai oleh tab "Bareng" dan rute detail.
///
/// Bila grup ternyata **sudah tak ada** (host menghapus / pemanggil dikeluarkan)
/// — server membalas `404 GROUP_NOT_FOUND` saat memuat — tahap **tidak**
/// dirender; [onGroupGone] dipanggil supaya penampung memuat ulang grup aktif
/// dan kembali ke keadaan "belum punya grup".
class KhatamGroupStage extends StatelessWidget {
  final String groupId;

  /// Grup yang sudah dipegang pemanggil (mis. grup yang baru saja dibuat),
  /// dipakai sebagai cadangan sebelum detail dari server tiba — agar tahap yang
  /// benar yang tampil tanpa menunggu jaringan.
  final KhatamGroup? group;

  /// Diteruskan ke [GroupDetailView] saat pengguna keluar grup (**aksi**).
  final VoidCallback? onLeaveGroup;

  /// Diteruskan ke [GroupDetailView] sebagai **notifikasi** setelah host
  /// menghapus permanen grup, agar penampung bereaksi (mis. tab "Bareng"
  /// kembali ke keadaan kosong, atau rute tautan langsung bernavigasi).
  final VoidCallback? onGroupRemoved;

  /// Dipanggil sekali saat muat menemukan grup sudah tak ada (`404`/`403`
  /// grup-hilang) — penampung memuat ulang agar kembali ke keadaan "belum
  /// punya grup".
  final VoidCallback? onGroupGone;

  /// Dipanggil setelah pengguna menekan "Selesai" pada overlay grup tuntas.
  /// `null` = overlay hanya menutup (dipakai bila pemanggil tak punya tujuan).
  final VoidCallback? onGroupCompleted;

  /// Tombol opsional di kiri judul (mis. "kembali" pada rute tautan langsung).
  final Widget? headerLeading;

  const KhatamGroupStage({
    super.key,
    required this.groupId,
    this.group,
    this.onLeaveGroup,
    this.onGroupRemoved,
    this.onGroupGone,
    this.onGroupCompleted,
    this.headerLeading,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = GetIt.I<GroupDetailBloc>(param1: groupId);
        final seeded = group;
        // Lobby tak butuh Detail penuh: pakai hasil POST/GET /me yang sudah
        // membawa group + roster. Detail baru dimuat setelah grup berjalan.
        if (seeded != null && !seeded.isStarted) {
          bloc.add(SeedGroupDetail(seeded));
        } else {
          bloc.add(const LoadGroupDetail());
        }
        return bloc;
      },
      child: GroupCompletionGate(
        onFinished: onGroupCompleted ?? () {},
        child: BlocBuilder<GroupDetailBloc, GroupDetailState>(
          builder: (context, state) {
            // Grup sudah tak ada (host menghapus / pemanggil dikeluarkan): jangan
            // render tahap apa pun. Beri tahu penampung di frame berikutnya —
            // tak boleh memicu perubahan state saat build.
            if (isGroupGoneCode(state.errorCode)) {
              if (onGroupGone != null) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onGroupGone!(),
                );
              }
              return const SizedBox.shrink();
            }

            // Pakai grup dari server bila sudah ada, kalau tidak jatuh ke grup
            // yang dipegang pemanggil selama pemuatan berlangsung.
            final current = state.group ?? group;

            // Grup belum/tak terbaca (sedang memuat, atau gagal): serahkan ke
            // [GroupDetailView], yang menangani kerangka memuat & layar galat.
            if (current == null) {
              return GroupDetailView(
                onLeaveGroup: onLeaveGroup,
                onGroupRemoved: onGroupRemoved,
                headerLeading: headerLeading,
              );
            }

            if (!current.isStarted) {
              return GroupLobbyView(
                groupId: groupId,
                onGroupRemoved: onGroupRemoved,
                headerLeading: headerLeading,
              );
            }
            return GroupDetailView(
              onLeaveGroup: onLeaveGroup,
              onGroupRemoved: onGroupRemoved,
              headerLeading: headerLeading,
            );
          },
        ),
      ),
    );
  }
}
