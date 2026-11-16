import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

import '../milestone_demo.dart';
import '../widgets/milestone_trophy_tile.dart';

/// Semua trofi kegiatan: dari 10 jadwal sampai 9000 jadwal.
///
/// Rak di layar Pencapaian hanya menampilkan enam trofi di sekitar progres;
/// halaman ini menyimpan tangga lengkapnya supaya tidak ada pencapaian yang
/// hilang dari pandangan.
///
/// shortcut: angka masih dummy dari [milestone_demo], diganti state cubit saat
/// `GET /api/v1/milestones` tersedia.
class MilestoneActivityPage extends StatelessWidget {
  /// Jumlah jadwal yang sudah diselesaikan bersama Qurafy.
  final int schedulesCompleted;

  const MilestoneActivityPage({
    super.key,
    this.schedulesCompleted = kDemoSchedulesCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final nextTarget = kActivityTrophies
        .firstWhere(
          (trophy) => schedulesCompleted < trophy.target,
          orElse: () => kActivityTrophies.last,
        )
        .target;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Kegiatan',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space4,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const perRow = 3;
            final itemWidth =
                (constraints.maxWidth - (perRow - 1) * QurafySpacing.space2) /
                perRow;
            return Wrap(
              spacing: QurafySpacing.space2,
              runSpacing: QurafySpacing.space4,
              children: [
                for (final trophy in kActivityTrophies)
                  SizedBox(
                    width: itemWidth,
                    child: MilestoneTrophyTile(
                      trophy: trophy,
                      achieved: schedulesCompleted >= trophy.target,
                      isNext: trophy.target == nextTarget,
                      caption: schedulesCompleted >= trophy.target
                          ? 'Tercapai'
                          : '${trophy.target - schedulesCompleted} jadwal lagi',
                      size: 64.0,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
