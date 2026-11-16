import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../domain/entities/milestone_trophy.dart';
import '../cubit/milestone_cubit.dart';
import '../cubit/milestone_state.dart';
import 'milestone_preview_card.dart';

/// Kartu ringkas Pencapaian di layar Pengaturan, disambungkan ke
/// `GET /api/v1/milestones` (§13.2).
///
/// Selama memuat, ruang kartu diisi skeleton dengan tinggi yang sama supaya
/// tata letak tidak melompat. Saat gagal, kartu disembunyikan — pengaturan
/// tetap bisa dipakai tanpa menunggu data pencapaian.
class MilestonePreviewHost extends StatelessWidget {
  final VoidCallback? onSeeAll;

  const MilestonePreviewHost({super.key, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<MilestoneCubit>()..load(),
      child: BlocBuilder<MilestoneCubit, MilestoneState>(
        builder: (context, state) {
          if (state is MilestoneInitial || state is MilestoneLoading) {
            return const _MilestonePreviewSkeleton();
          }
          if (state is! MilestoneLoaded) return const SizedBox.shrink();

          final progress = state.progress;
          final unlockedCodes = progress.unlockedSpecialCodes;
          final unlockedTitles = {
            for (final trophy in kSpecialTrophies)
              if (trophy.code != null && unlockedCodes.contains(trophy.code))
                trophy.title,
          };

          return MilestonePreviewCard(
            juzCompleted: progress.juzCompleted,
            schedulesCompleted: progress.schedulesCompleted,
            khatamCount: progress.khatamCount,
            currentStreak: progress.longestStreakDays,
            unlockedSpecialTitles: unlockedTitles,
            onSeeAll: onSeeAll,
          );
        },
      ),
    );
  }
}

/// Kerangka kartu dengan bentuk yang sama seperti isinya — judul, subjudul,
/// empat lencana, dan labelnya — supaya tinggi kartu tidak melompat.
class _MilestonePreviewSkeleton extends StatelessWidget {
  const _MilestonePreviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QfSkeleton(width: 96, height: 16),
                  SizedBox(height: 4),
                  QfSkeleton(width: 196, height: 12),
                ],
              ),
            ),
            const QfSkeleton(width: 64, height: 12),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3 + 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 4; i++)
              const Expanded(
                child: Column(
                  children: [
                    QfSkeleton.circle(size: 48),
                    SizedBox(height: QurafySpacing.space2),
                    QfSkeleton(width: 34, height: 11),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
