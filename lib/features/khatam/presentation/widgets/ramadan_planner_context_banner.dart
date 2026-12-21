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
import '../../../ramadan/domain/entities/ramadan_plan_timing.dart';
import '../../../ramadan/presentation/state/ramadan_preview_mode.dart';
import '../../domain/entities/khatam_plan.dart';
import '../utils/plan_formatters.dart';

/// Banner konteks Ramadan adaptif di bagian atas [KhatamPlanPage] untuk
/// rencana khatam aktif.
///
/// Hanya tampil saat [RamadanPreviewMode] aktif dan [plan] bersinggungan
/// dengan jendela Ramadan 1448 H menurut [RamadanPlanTiming.resolve]:
/// - [RamadanPlanTiming.afterRamadan]: menginformasikan tanggal khatam saat ini
///   dan mengajak menyesuaikan target ke akhir Ramadan lewat [onAdjustPlan].
/// - [RamadanPlanTiming.duringRamadan]: merayakan target khatam di bulan
///   Ramadan dengan tombol tutup yang disimpan di memori sesi per kombinasi
///   `plan.id` dan `plan.targetDate`.
/// - `plan == null` atau [RamadanPlanTiming.none]: tidak dirender.
class RamadanPlannerContextBanner extends StatefulWidget {
  static const Key bannerKey = ValueKey('ramadan_planner_context_banner');
  static const Key afterBannerKey = ValueKey('ramadan_planner_banner_after');
  static const Key duringBannerKey = ValueKey('ramadan_planner_banner_during');
  static const Key adjustCtaKey = ValueKey('ramadan_planner_adjust_cta');
  static const Key closeButtonKey = ValueKey('ramadan_planner_banner_close');

  static final ValueNotifier<Set<String>> _dismissedKeys =
      ValueNotifier<Set<String>>(<String>{});

  /// Mengosongkan daftar banner `duringRamadan` yang ditutup dalam sesi ini
  /// agar banner muncul kembali, berguna untuk pengujian dan reset pratinjau.
  static void resetDismissed() {
    if (_dismissedKeys.value.isEmpty) return;
    _dismissedKeys.value = <String>{};
  }

  /// Membentuk kunci penutupan unik untuk pasangan identitas dan tanggal target
  /// [plan] sehingga perubahan target memunculkan kembali banner.
  static String _dismissKeyFor(KhatamPlan plan) {
    final normalizedTarget = RamadanPlanTimingWindow.normalizeDate(
      plan.targetDate,
    );
    return '${plan.id}:${KhatamPlan.dateKey(normalizedTarget)}';
  }

  final KhatamPlan? plan;
  final VoidCallback? onAdjustPlan;
  final EdgeInsetsGeometry margin;

  const RamadanPlannerContextBanner({
    super.key,
    required this.plan,
    this.onAdjustPlan,
    this.margin = EdgeInsets.zero,
  });

  @override
  State<RamadanPlannerContextBanner> createState() =>
      _RamadanPlannerContextBannerState();
}

class _RamadanPlannerContextBannerState
    extends State<RamadanPlannerContextBanner> {
  /// Menandai banner `duringRamadan` untuk [plan] sebagai ditutup selama sesi
  /// berjalan.
  void _dismissForPlan(KhatamPlan plan) {
    final key = RamadanPlannerContextBanner._dismissKeyFor(plan);
    final current = RamadanPlannerContextBanner._dismissedKeys.value;
    if (current.contains(key)) return;
    RamadanPlannerContextBanner._dismissedKeys.value = {...current, key};
  }

  @override
  Widget build(BuildContext context) {
    final activePlan = widget.plan;
    if (activePlan == null) return const SizedBox.shrink();

    return ValueListenableBuilder<bool>(
      valueListenable: RamadanPreviewMode.instance,
      builder: (context, isEnabled, _) {
        if (!isEnabled) return const SizedBox.shrink();

        final timing = RamadanPlanTiming.resolve(
          startDate: activePlan.startDate,
          targetDate: activePlan.targetDate,
        );
        if (timing == RamadanPlanTiming.none) {
          return const SizedBox.shrink();
        }

        if (timing == RamadanPlanTiming.duringRamadan) {
          return ValueListenableBuilder<Set<String>>(
            valueListenable: RamadanPlannerContextBanner._dismissedKeys,
            builder: (context, dismissedKeys, _) {
              final dismissKey = RamadanPlannerContextBanner._dismissKeyFor(
                activePlan,
              );
              if (dismissedKeys.contains(dismissKey)) {
                return const SizedBox.shrink();
              }
              return Padding(
                key: RamadanPlannerContextBanner.bannerKey,
                padding: widget.margin,
                child: _DuringRamadanBannerCard(
                  plan: activePlan,
                  onDismiss: () => _dismissForPlan(activePlan),
                ),
              );
            },
          );
        }

        return Padding(
          key: RamadanPlannerContextBanner.bannerKey,
          padding: widget.margin,
          child: _AfterRamadanBannerCard(
            plan: activePlan,
            onAdjustPlan:
                widget.onAdjustPlan ??
                () => AppNavigator.openCreatePlan(
                  context: context,
                  ramadanFlow: true,
                ),
          ),
        );
      },
    );
  }
}

/// Kartu banner informatif saat target rencana aktif jatuh setelah Ramadan
/// 1448 H, mengajak pengguna menyesuaikan target agar khatam di akhir Ramadan.
class _AfterRamadanBannerCard extends StatelessWidget {
  final KhatamPlan plan;
  final VoidCallback onAdjustPlan;

  const _AfterRamadanBannerCard({
    required this.plan,
    required this.onAdjustPlan,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isRamadanTheme = RamadanThemeMarker.isActiveIn(context);
    final presenceTrophy = milestoneTrophyByCode('ramadan_presence_2027');
    final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');
    final targetLong = formatLocalizedLongDate(context, plan.targetDate);
    final ramadanEndLong = formatLocalizedLongDate(
      context,
      RamadanPlanTimingWindow.end,
    );
    final targetShort = formatLocalizedShortDate(context, plan.targetDate);
    final ramadanEndShort = formatLocalizedShortDate(
      context,
      RamadanPlanTimingWindow.end,
    );

    return QfSurfaceCard(
      key: RamadanPlannerContextBanner.afterBannerKey,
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
                    const SizedBox(height: 6.0),
                    Text(
                      l10n.ramadanPlannerAfterTitle(targetLong),
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      l10n.ramadanPlannerAfterMessage(ramadanEndLong),
                      style: typography.caption.copyWith(
                        color: colors.body,
                        fontSize: 12.5,
                        height: 1.45,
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
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: QurafySpacing.space2,
            children: [
              _DateMetaPill(
                label: l10n.ramadanPlannerCurrentTargetLabel,
                value: targetShort,
                backgroundColor: colors.edgeSoft,
                borderColor: colors.edge,
              ),
              _DateMetaPill(
                label: l10n.ramadanPlannerRamadanEndLabel,
                value: ramadanEndShort,
                backgroundColor: ornament.goldSoft,
                borderColor: ornament.goldBorder,
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          _RamadanBannerBadgeRow(
            label: l10n.ramadanPlannerCurrentBadgeLabel,
            title: l10n.ramadanCollectionPresenceTitle,
            trophy: presenceTrophy,
            backgroundColor: ornament.emeraldSoft,
            borderColor: ornament.emeraldBorder,
          ),
          const SizedBox(height: QurafySpacing.space2),
          _RamadanBannerBadgeRow(
            label: l10n.ramadanPlannerPotentialBadgeLabel,
            title: l10n.ramadanCollectionKhatamTitle,
            trophy: khatamTrophy,
            backgroundColor: ornament.goldSoft,
            borderColor: ornament.goldBorder,
          ),
          const SizedBox(height: QurafySpacing.space3),
          _RamadanAdjustCta(
            label: l10n.ramadanPlannerAfterCta,
            onTap: onAdjustPlan,
          ),
        ],
      ),
    );
  }
}

/// Kartu banner selebratif elegan saat target rencana aktif jatuh di dalam
/// jendela Ramadan 1448 H, disertai tombol tutup di pojok kanan atas.
class _DuringRamadanBannerCard extends StatelessWidget {
  final KhatamPlan plan;
  final VoidCallback onDismiss;

  const _DuringRamadanBannerCard({required this.plan, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRamadanTheme = RamadanThemeMarker.isActiveIn(context);
    final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');
    final targetLong = formatLocalizedLongDate(context, plan.targetDate);
    final cardSurface = isDark
        ? Color.alphaBlend(ornament.emeraldSoft, colors.surface)
        : ornament.goldSoft;

    return QfSurfaceCard(
      key: RamadanPlannerContextBanner.duringBannerKey,
      radius: 18.0,
      color: cardSurface,
      border: Border.all(color: ornament.goldBorder, width: 1.0),
      shadow: const [],
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const RamadanBrandMark(size: 13.0),
                          const SizedBox(width: QurafySpacing.space2),
                          Expanded(
                            child: Text(
                              l10n.ramadanCreateDuringTitle,
                              style: typography.caption.copyWith(
                                color: ornament.emerald,
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        l10n.ramadanPlannerDuringTitle,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        l10n.ramadanPlannerTargetDateValue(targetLong),
                        style: typography.caption.copyWith(
                          color: colors.body,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    key: RamadanPlannerContextBanner.closeButtonKey,
                    onPressed: onDismiss,
                    tooltip: l10n.ramadanPlannerBannerCloseTooltip,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 48.0,
                      minHeight: 48.0,
                    ),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48.0, 48.0),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    icon: Icon(LucideIcons.x, size: 18.0, color: colors.body),
                  ),
                  if (isRamadanTheme)
                    const Padding(
                      padding: EdgeInsets.only(right: 4.0),
                      child: RamadanLanternStarAccent(size: 40.0, opacity: 1.0),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Padding(
            padding: const EdgeInsets.only(right: 4.0),
            child: _RamadanBannerBadgeRow(
              title: l10n.ramadanCollectionKhatamTitle,
              subtitle: l10n.ramadanPlannerDuringBadgeMessage,
              trophy: khatamTrophy,
              badgeSize: 32.0,
              backgroundColor: colors.surface,
              borderColor: ornament.goldBorder,
            ),
          ),
        ],
      ),
    );
  }
}

/// Keping ringkas perbandingan tanggal target rencana dan batas akhir Ramadan
/// yang dapat melipat baris dengan aman di layar 320dp + skala teks 1.3x.
class _DateMetaPill extends StatelessWidget {
  final String label;
  final String value;
  final Color backgroundColor;
  final Color borderColor;

  const _DateMetaPill({
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Text.rich(
        TextSpan(
          style: typography.caption.copyWith(
            color: colors.body,
            fontSize: 12.0,
            height: 1.3,
          ),
          children: [
            TextSpan(text: '$label: '),
            TextSpan(
              text: value,
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris datar pratinjau satu lencana Ramadan beserta keterangannya.
class _RamadanBannerBadgeRow extends StatelessWidget {
  final String? label;
  final String title;
  final String? subtitle;
  final MilestoneTrophy? trophy;
  final double badgeSize;
  final Color backgroundColor;
  final Color borderColor;

  const _RamadanBannerBadgeRow({
    this.label,
    required this.title,
    this.subtitle,
    required this.trophy,
    this.badgeSize = 26.0,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (trophy != null) ...[
            ExcludeSemantics(
              child: TrophyBadge(
                target: trophy!.target,
                tier: trophy!.tier,
                achieved: true,
                size: badgeSize,
                shape: trophy!.shape,
                icon: trophy!.icon,
                customLabel: trophy!.customLabel,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null) ...[
                  Text(
                    label!,
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                ],
                Text(
                  title,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle!,
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontSize: 12.0,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol utama (>=48dp) pada banner `afterRamadan` untuk membuka pengaturan
/// ulang target rencana khatam.
class _RamadanAdjustCta extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _RamadanAdjustCta({required this.label, required this.onTap});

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
            key: RamadanPlannerContextBanner.adjustCtaKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(12.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 48.0,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 12.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: typography.label.copyWith(
                          color: colors.onAccent,
                          fontSize: 13.5,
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
