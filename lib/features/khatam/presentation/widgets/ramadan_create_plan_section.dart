import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../../../ramadan/domain/entities/ramadan_plan_timing.dart';
import '../utils/plan_formatters.dart';

/// Kartu informasi otomatis konteks Ramadan pada [CreatePlanPage].
///
/// Mengklasifikasikan [startDate] dan [targetDate] secara otomatis melalui
/// [RamadanPlanTiming.resolve] tanpa meminta pengguna memilih opsi secara
/// manual, lalu menampilkan status yang sesuai beserta pratinjau lencana
/// Ramadan bila rentang rencana bersinggungan dengan Ramadan 1448 H.
class RamadanCreatePlanSection extends StatelessWidget {
  static const Key dynamicInfoKey = ValueKey('ramadan_plan_dynamic_info');
  static const Key timingDuringKey = ValueKey('ramadan_plan_timing_during');
  static const Key timingAfterKey = ValueKey('ramadan_plan_timing_after');
  static const Key timingNoneKey = ValueKey('ramadan_plan_timing_none');
  static const Key badgeKey = ValueKey('ramadan_plan_badge');

  final DateTime startDate;
  final DateTime targetDate;
  final int? targetDays;

  const RamadanCreatePlanSection({
    super.key,
    required this.startDate,
    required this.targetDate,
    this.targetDays,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final timing = RamadanPlanTiming.resolve(
      startDate: startDate,
      targetDate: targetDate,
    );
    final resolvedDays =
        (targetDays ?? inclusiveDayCount(startDate, targetDate)).clamp(1, 3650);
    final startLabel = formatLocalizedShortDate(context, startDate);
    final targetLabel = formatLocalizedShortDate(context, targetDate);
    final scheduleMeta = l10n.ramadanCreateScheduleMeta(
      resolvedDays,
      startLabel,
      targetLabel,
    );

    final badgeCode = timing.badgeCode;
    final trophy = badgeCode == null ? null : milestoneTrophyByCode(badgeCode);

    final timingKey = switch (timing) {
      RamadanPlanTiming.duringRamadan => timingDuringKey,
      RamadanPlanTiming.afterRamadan => timingAfterKey,
      RamadanPlanTiming.none => timingNoneKey,
    };
    final title = switch (timing) {
      RamadanPlanTiming.duringRamadan => l10n.ramadanCreateDuringTitle,
      RamadanPlanTiming.afterRamadan => l10n.ramadanCreateAfterTitle,
      RamadanPlanTiming.none => l10n.ramadanCreateNeutralTitle,
    };
    final message = switch (timing) {
      RamadanPlanTiming.duringRamadan => l10n.ramadanCreateDuringMessage,
      RamadanPlanTiming.afterRamadan => l10n.ramadanCreateAfterMessage,
      RamadanPlanTiming.none => l10n.ramadanCreateNeutralMessage,
    };
    final mutedEmeraldBorder = Color.alphaBlend(
      ornament.ketupatDark.withValues(alpha: isDark ? 0.55 : 0.30),
      colors.edge,
    );
    final borderColor = switch (timing) {
      RamadanPlanTiming.duringRamadan => ornament.goldBorder,
      RamadanPlanTiming.afterRamadan => mutedEmeraldBorder,
      RamadanPlanTiming.none => isDark ? colors.edge : colors.edgeSoft,
    };

    return Semantics(
      container: true,
      liveRegion: true,
      child: QfSurfaceCard(
        key: dynamicInfoKey,
        radius: 20.0,
        color: colors.surface,
        border: Border.all(color: borderColor, width: 1.0),
        shadow: const [],
        padding: const EdgeInsets.all(18.0),
        child: Column(
          key: timingKey,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (timing == RamadanPlanTiming.none)
                  Icon(LucideIcons.calendar, size: 14.0, color: colors.muted)
                else
                  const RamadanBrandMark(size: 13.0),
                const SizedBox(width: QurafySpacing.space2),
                Expanded(
                  child: Text(
                    l10n.ramadanCreateSectionTitle,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              title,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              message,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              scheduleMeta,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.35,
              ),
            ),
            if (timing != RamadanPlanTiming.none && trophy != null) ...[
              const SizedBox(height: QurafySpacing.space3),
              _RamadanRewardBadgeCard(
                timing: timing,
                trophy: trophy,
                borderColor: timing == RamadanPlanTiming.duringRamadan
                    ? ornament.goldBorder
                    : mutedEmeraldBorder,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pratinjau lencana Ramadan yang berpeluang diraih sesuai klasifikasi
/// [RamadanPlanTiming] dari rentang tanggal rencana.
class _RamadanRewardBadgeCard extends StatelessWidget {
  final RamadanPlanTiming timing;
  final MilestoneTrophy trophy;
  final Color borderColor;

  const _RamadanRewardBadgeCard({
    required this.timing,
    required this.trophy,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDuring = timing == RamadanPlanTiming.duringRamadan;
    final badgeTitle = isDuring
        ? l10n.ramadanCollectionKhatamTitle
        : l10n.ramadanCollectionPresenceTitle;
    final badgeDesc = isDuring
        ? l10n.ramadanCreateBadgeDuringDesc
        : l10n.ramadanCreateBadgeAfterDesc;

    return Container(
      key: RamadanCreatePlanSection.badgeKey,
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: isDuring ? ornament.goldSoft : colors.paper,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: TrophyBadge(
              target: trophy.target,
              tier: trophy.tier,
              achieved: true,
              size: 40.0,
              shape: trophy.shape,
              icon: trophy.icon,
              customLabel: trophy.customLabel,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.ramadanCreateBadgeLabel,
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  badgeTitle,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  badgeDesc,
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 12.0,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
