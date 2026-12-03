import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/failure_copy.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

import '../cubit/milestone_cubit.dart';
import '../cubit/milestone_state.dart';
import '../widgets/milestone_trophy_tile.dart';

/// Semua trofi kegiatan: dari 10 jadwal sampai 9000 jadwal.
///
/// Rak di layar Pencapaian hanya menampilkan enam trofi di sekitar progres;
/// halaman ini menyimpan tangga lengkapnya supaya tidak ada pencapaian yang
/// hilang dari pandangan. Angka berasal dari `GET /api/v1/milestones` (§13.2).
class MilestoneActivityPage extends StatelessWidget {
  const MilestoneActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<MilestoneCubit>()..load(),
      child: const _MilestoneActivityPageView(),
    );
  }
}

class _MilestoneActivityPageView extends StatelessWidget {
  const _MilestoneActivityPageView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
          context.l10n.milestoneCategoryActivity,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<MilestoneCubit, MilestoneState>(
        builder: (context, state) {
          if (state is MilestoneInitial || state is MilestoneLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is MilestoneError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      localizedFailureMessage(
                        context,
                        code: state.code,
                        message: state.message,
                      ),
                      textAlign: TextAlign.center,
                      style: typography.body.copyWith(color: colors.muted),
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    TextButton(
                      onPressed: () => context.read<MilestoneCubit>().load(),
                      child: Text(
                        context.l10n.commonRetry,
                        style: typography.body.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return _ActivityLadder(
            schedulesCompleted:
                (state as MilestoneLoaded).progress.schedulesCompleted,
          );
        },
      ),
    );
  }
}

class _ActivityLadder extends StatelessWidget {
  final int schedulesCompleted;

  const _ActivityLadder({required this.schedulesCompleted});

  @override
  Widget build(BuildContext context) {
    final nextTarget = kActivityTrophies
        .firstWhere(
          (trophy) => schedulesCompleted < trophy.target,
          orElse: () => kActivityTrophies.last,
        )
        .target;

    return SingleChildScrollView(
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
                        ? context.l10n.milestoneAchieved
                        : context.l10n.milestoneSchedulesRemaining(
                            trophy.target - schedulesCompleted,
                          ),
                    size: 64.0,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
