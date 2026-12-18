import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

import 'trophy_badge.dart';
import 'trophy_reveal_dialog.dart';

import 'milestone_l10n.dart';

/// Satu trofi di rak Pencapaian: lencana, judul, dan keterangan status.
///
/// Trofi yang belum tercapai tidak bisa diketuk, jadi tidak ada splash dan
/// tidak ada overlay kosong.
class MilestoneTrophyTile extends StatelessWidget {
  final MilestoneTrophy trophy;
  final bool achieved;
  final bool isNext;
  final String caption;
  final double size;

  const MilestoneTrophyTile({
    super.key,
    required this.trophy,
    required this.achieved,
    required this.isNext,
    required this.caption,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final title = localizedMilestoneTitle(context, trophy);

    return Semantics(
      label: context.l10n.milestoneSemanticsStatus(title, caption),
      button: achieved,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        onTap: achieved
            ? () => showTrophyReveal(
                context,
                trophy: trophy,
                achieved: true,
                caption: context.l10n.milestoneAchieved,
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TrophyBadge(
                target: trophy.target,
                tier: trophy.tier,
                achieved: achieved,
                size: size,
                shape: trophy.shape,
                icon: trophy.icon,
                customLabel: trophy.customLabel,
                imageAsset: trophy.imageAsset,
                crownCount: trophy.crownCount,
                juzLevel: trophy.juzLevel,
                activityLevel: trophy.activityLevel,
                streakLevel: trophy.streakLevel,
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  height: 1.2,
                  fontWeight: isNext ? FontWeight.w600 : FontWeight.w400,
                  color: achieved ? colors.ink : colors.muted,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                caption,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  fontSize: 10.0,
                  height: 1.2,
                  color: achieved || isNext ? colors.accentDeep : colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
