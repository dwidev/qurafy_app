import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
/// - [RamadanPlanTiming.afterRamadan]: kartu putih bersih dengan ilustrasi
///   lentera-ketupat lembut, ringkasan target 1 baris, chip peluang lencana,
///   dan pill CTA zamrud untuk menyesuaikan jadwal lewat [onAdjustPlan].
/// - [RamadanPlanTiming.duringRamadan]: kartu bernuansa zamrud lembut dengan
///   ilustrasi selebratif, tanggal target, chip lencana Khatam Ramadan 1448 H,
///   serta tombol tutup yang disimpan di memori sesi per kombinasi `plan.id`
///   dan `plan.targetDate`.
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

/// Kartu putih bersih bernuansa ramah saat target rencana jatuh setelah
/// Ramadan 1448 H, mengajak pengguna menyesuaikan jadwal ke akhir Ramadan.
class _AfterRamadanBannerCard extends StatelessWidget {
  static const double _cardRadius = 20.0;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');
    final targetShort = formatLocalizedShortDate(context, plan.targetDate);
    final ramadanEndShort = formatLocalizedShortDate(
      context,
      RamadanPlanTimingWindow.end,
    );
    final chipBackground = isDark
        ? Color.alphaBlend(ornament.goldSoft, colors.surface)
        : ornament.goldSoft;

    return QfSurfaceCard(
      key: RamadanPlannerContextBanner.afterBannerKey,
      radius: _cardRadius,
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
                    Text(
                      l10n.ramadanPlannerAfterHeading,
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 15.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                      l10n.ramadanPlannerAfterDatesSummary(
                        targetShort,
                        ramadanEndShort,
                      ),
                      style: typography.caption.copyWith(
                        color: colors.body,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              const RamadanBannerIllustration(
                mood: RamadanBannerIllustrationMood.gentle,
                size: 60.0,
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          _CompactBadgeChip(
            trophy: khatamTrophy,
            label: l10n.ramadanPlannerAfterBadgeOpportunity(
              l10n.ramadanCollectionKhatamTitle,
            ),
            backgroundColor: chipBackground,
            borderColor: ornament.goldBorder,
          ),
          const SizedBox(height: 14.0),
          _RamadanPillCta(
            label: l10n.ramadanPlannerAfterCtaRamadan,
            onTap: onAdjustPlan,
          ),
        ],
      ),
    );
  }
}

/// Kartu selebratif bernuansa zamrud lembut saat target rencana aktif jatuh
/// di dalam Ramadan 1448 H, disertai tombol tutup halus di pojok kanan atas.
class _DuringRamadanBannerCard extends StatelessWidget {
  static const double _cardRadius = 20.0;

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
    final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');
    final targetShort = formatLocalizedShortDate(context, plan.targetDate);
    final cardSurface = Color.alphaBlend(
      ornament.emerald.withValues(alpha: isDark ? 0.11 : 0.055),
      colors.surface,
    );

    return QfSurfaceCard(
      key: RamadanPlannerContextBanner.duringBannerKey,
      radius: _cardRadius,
      color: cardSurface,
      border: Border.all(color: ornament.emeraldBorder, width: 1.0),
      shadow: const [],
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 8.0, 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.ramadanPlannerDuringHeading,
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    l10n.ramadanPlannerDuringTargetLine(targetShort),
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  _CompactBadgeChip(
                    trophy: khatamTrophy,
                    label: l10n.ramadanCollectionKhatamTitle,
                    backgroundColor: colors.surface,
                    borderColor: ornament.emeraldBorder,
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
              const Padding(
                padding: EdgeInsets.only(right: 6.0),
                child: RamadanBannerIllustration(
                  mood: RamadanBannerIllustrationMood.festive,
                  size: 58.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chip ringkas satu baris berisi [TrophyBadge] kecil dan label lencana Ramadan
/// yang fleksibel agar aman di lebar 320dp + skala teks 1.3x.
class _CompactBadgeChip extends StatelessWidget {
  final MilestoneTrophy? trophy;
  final String label;
  final Color backgroundColor;
  final Color borderColor;

  const _CompactBadgeChip({
    required this.trophy,
    required this.label,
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
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: borderColor, width: 1.0),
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
            const SizedBox(width: 8.0),
          ],
          Flexible(
            child: Text(
              label,
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol pill zamrud (>=48dp) pada banner `afterRamadan` untuk menyesuaikan
/// target khatam ke bulan Ramadan.
class _RamadanPillCta extends StatelessWidget {
  static const double _pillRadius = 999.0;

  final String label;
  final VoidCallback onTap;

  const _RamadanPillCta({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foregroundColor = isDark ? colors.onAccent : Colors.white;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(_pillRadius),
        child: Ink(
          decoration: BoxDecoration(
            color: ornament.emerald,
            borderRadius: BorderRadius.circular(_pillRadius),
          ),
          child: InkWell(
            key: RamadanPlannerContextBanner.adjustCtaKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(_pillRadius),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 48.0,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18.0,
                  vertical: 12.0,
                ),
                child: Center(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: typography.label.copyWith(
                      color: foregroundColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
