import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

import '../widgets/group_stage_view.dart';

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
      backgroundColor: colors.paper,
      body: KhatamGroupStage(
        groupId: groupId,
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
