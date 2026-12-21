import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_ornaments.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../../../ramadan/domain/entities/ramadan_plan_timing.dart';

/// Blok inline informasi otomatis konteks Ramadan di dalam kartu Ringkasan
/// [CreatePlanPage].
///
/// Mengklasifikasikan [startDate] dan [targetDate] secara otomatis melalui
/// [RamadanPlanTiming.resolve], menampilkan status timing Ramadan, pratinjau
/// [TrophyBadge] saat bersinggungan dengan Ramadan 1448 H, serta aksen lentera
/// dan bintang ketika tema Ramadan sedang aktif — tanpa kartu atau section
/// terpisah.
class RamadanPlanSummaryInfo extends StatelessWidget {
  static const Key dynamicInfoKey = ValueKey('ramadan_plan_dynamic_info');
  static const Key timingDuringKey = ValueKey('ramadan_plan_timing_during');
  static const Key timingAfterKey = ValueKey('ramadan_plan_timing_after');
  static const Key timingNoneKey = ValueKey('ramadan_plan_timing_none');
  static const Key badgeKey = ValueKey('ramadan_plan_badge');

  final DateTime startDate;
  final DateTime targetDate;

  const RamadanPlanSummaryInfo({
    super.key,
    required this.startDate,
    required this.targetDate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final showOrnament = RamadanThemeMarker.isActiveIn(context);

    final timing = RamadanPlanTiming.resolve(
      startDate: startDate,
      targetDate: targetDate,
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

    return Semantics(
      container: true,
      liveRegion: true,
      child: Column(
        key: dynamicInfoKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            key: timingKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (timing == RamadanPlanTiming.none)
                              Icon(
                                LucideIcons.calendar,
                                size: 13.5,
                                color: colors.muted,
                              )
                            else
                              const RamadanBrandMark(size: 12.5),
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
                        const SizedBox(height: 4.0),
                        Text(
                          title,
                          style: typography.body.copyWith(
                            color: colors.ink,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showOrnament) ...[
                    const SizedBox(width: QurafySpacing.space2),
                    const RamadanLanternStarAccent(size: 38.0),
                  ],
                ],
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
              if (timing != RamadanPlanTiming.none && trophy != null) ...[
                const SizedBox(height: QurafySpacing.space3),
                _RamadanInlineRewardBadge(
                  timing: timing,
                  trophy: trophy,
                  borderColor: timing == RamadanPlanTiming.duringRamadan
                      ? ornament.goldBorder
                      : ornament.emeraldBorder,
                  backgroundColor: timing == RamadanPlanTiming.duringRamadan
                      ? ornament.goldSoft
                      : ornament.emeraldSoft,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Baris pratinjau lencana Ramadan inline di dalam kartu Ringkasan sesuai
/// hasil klasifikasi [RamadanPlanTiming].
class _RamadanInlineRewardBadge extends StatelessWidget {
  final RamadanPlanTiming timing;
  final MilestoneTrophy trophy;
  final Color borderColor;
  final Color backgroundColor;

  const _RamadanInlineRewardBadge({
    required this.timing,
    required this.trophy,
    required this.borderColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isDuring = timing == RamadanPlanTiming.duringRamadan;
    final badgeTitle = isDuring
        ? l10n.ramadanCollectionKhatamTitle
        : l10n.ramadanCollectionPresenceTitle;
    final badgeDesc = isDuring
        ? l10n.ramadanCreateBadgeDuringDesc
        : l10n.ramadanCreateBadgeAfterDesc;

    return Container(
      key: RamadanPlanSummaryInfo.badgeKey,
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: backgroundColor,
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
              size: 38.0,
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
