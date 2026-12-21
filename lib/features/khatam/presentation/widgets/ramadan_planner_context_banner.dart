import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_ornaments.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../../../ramadan/presentation/state/ramadan_preview_mode.dart';

/// Kartu konteks Ramadan ringkas di bagian atas [KhatamPlanPage].
///
/// Hanya tampil saat [RamadanPreviewMode] aktif. Menyajikan status kebiasaan
/// Ramadan statis (pratinjau UI), pratinjau dua lencana yang bisa diraih,
/// serta aksi cepat untuk membuka alur buat rencana dengan konteks Ramadan.
class RamadanPlannerContextBanner extends StatelessWidget {
  static const Key bannerKey = ValueKey('ramadan_planner_context_banner');
  static const Key ctaKey = ValueKey('ramadan_planner_context_cta');

  final EdgeInsetsGeometry margin;
  final VoidCallback? onConfigureTap;

  const RamadanPlannerContextBanner({
    super.key,
    this.margin = EdgeInsets.zero,
    this.onConfigureTap,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: RamadanPreviewMode.instance,
      builder: (context, isEnabled, _) {
        if (!isEnabled) return const SizedBox.shrink();

        final colors = context.colors;
        final typography = context.typography;
        final l10n = context.l10n;
        final ornament = RamadanOrnamentPalette.of(context);
        final isRamadanTheme = RamadanThemeMarker.isActiveIn(context);
        final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');
        final presenceTrophy = milestoneTrophyByCode('ramadan_presence_2027');

        return Padding(
          padding: margin,
          child: QfSurfaceCard(
            key: bannerKey,
            radius: 18.0,
            color: colors.surface,
            border: Border.all(color: ornament.goldBorder, width: 1.0),
            shadow: const [],
            padding: QurafySpacing.all4,
            child: Column(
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
                              const RamadanBrandMark(size: 13.0),
                              const SizedBox(width: QurafySpacing.space2),
                              Expanded(
                                child: Text(
                                  l10n.ramadanPlannerContextTitle,
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6.0),
                          Text(
                            l10n.ramadanPlannerContextStatus,
                            style: typography.caption.copyWith(
                              color: colors.body,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isRamadanTheme) ...[
                      const SizedBox(width: QurafySpacing.space2),
                      const RamadanLanternStarAccent(size: 42.0),
                    ],
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),
                Text(
                  l10n.ramadanPlannerContextBadgesLabel,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6.0),
                Wrap(
                  spacing: QurafySpacing.space2,
                  runSpacing: QurafySpacing.space2,
                  children: [
                    _RamadanBadgeChip(
                      label: l10n.ramadanCollectionKhatamTitle,
                      trophy: khatamTrophy,
                    ),
                    _RamadanBadgeChip(
                      label: l10n.ramadanCollectionPresenceTitle,
                      trophy: presenceTrophy,
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),
                _RamadanConfigureCta(
                  label: l10n.ramadanPlannerContextCta,
                  onTap:
                      onConfigureTap ??
                      () => AppNavigator.openCreatePlan(
                        context: context,
                        ramadanFlow: true,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Label datar ringkas untuk satu lencana Ramadan yang bisa diraih.
class _RamadanBadgeChip extends StatelessWidget {
  final String label;
  final MilestoneTrophy? trophy;

  const _RamadanBadgeChip({required this.label, required this.trophy});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ornament = RamadanOrnamentPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: ornament.goldSoft,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: ornament.goldBorder, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trophy != null) ...[
            ExcludeSemantics(
              child: TrophyBadge(
                target: trophy!.target,
                tier: trophy!.tier,
                achieved: true,
                size: 20.0,
                shape: trophy!.shape,
                icon: trophy!.icon,
                customLabel: trophy!.customLabel,
              ),
            ),
            const SizedBox(width: 6.0),
          ],
          Flexible(
            child: Text(
              label,
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol sekunder ringkas (tinggi minimal 48dp) untuk membuka pengaturan
/// rencana Ramadan dari banner konteks planner.
class _RamadanConfigureCta extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _RamadanConfigureCta({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12.0),
        child: Ink(
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: InkWell(
            key: RamadanPlannerContextBanner.ctaKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(12.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 10.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        style: typography.label.copyWith(
                          color: colors.onAccent,
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 16.0,
                      color: colors.onAccent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
