import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/router/app_router.dart';

import '../group_stage_view.dart';

/// Halaman Detail grup untuk tautan langsung.
///
/// Tab "Bareng" sudah menampilkan grup pengguna tanpa perlu halaman ini; rute
/// ini hanya dipakai saat satu grup dibuka lewat tautan (`/khatam/groups/<id>`).
/// Isinya [KhatamGroupStage]: ruang tunggu bila grup belum dimulai, atau detail
/// aktif bila sudah. Tanpa app bar — hanya tombol kembali bulat yang mengambang
/// di atas isi, agar header grup menjadi fokus halaman.
class KhatamGroupDetailPage extends StatelessWidget {
  final String groupId;

  const KhatamGroupDetailPage({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: KhatamGroupStage(
        groupId: groupId,
        // Setelah host menghapus grup, rute tautan langsung tak punya tujuan
        // untuk kembali — arahkan ke tab "Bareng" (tampilan tanpa grup).
        onGroupRemoved: () => context.go(AppRouter.khatamGroupListPath),
        // Grup hilang saat dimuat (dihapus host / dikeluarkan) → sama: kembali
        // ke tab "Bareng" alih-alih menyangkut di tahap lama.
        onGroupGone: () => context.go(AppRouter.khatamGroupListPath),
        // "Selesai" pada overlay grup tuntas: tak ada halaman detail untuk
        // di-pop, jadi kembali ke daftar (yang kini menampilkan riwayat).
        onGroupCompleted: () => context.go(AppRouter.khatamGroupListPath),
        headerLeading: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.pop(),
            child: SizedBox(
              width: 40.0,
              height: 40.0,
              child: Icon(
                LucideIcons.chevronLeft,
                size: 22.0,
                color: colors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
