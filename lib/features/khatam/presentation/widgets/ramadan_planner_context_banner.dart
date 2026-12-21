import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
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
/// - [RamadanPlanTiming.afterRamadan]: banner full-bleed tanpa margin kiri/
///   kanan, subteks penyemangat, ringkasan target 1 baris, dua [TrophyBadge]
///   besar (Ramadan 1448 H dan Khatam Ramadan 1448 H), serta pill CTA zamrud
///   untuk menyesuaikan jadwal lewat [onAdjustPlan].
/// - [RamadanPlanTiming.duringRamadan]: banner full-bleed bernuansa zamrud
///   lembut dengan subteks penyemangat, tanggal target singkat, sorotan
///   [TrophyBadge] besar Khatam Ramadan 1448 H beserta info lencana, switch
///   dummy kecil di samping tombol tutup, serta tombol tutup yang disimpan di
///   memori sesi per kombinasi `plan.id` dan `plan.targetDate`.
/// - `plan == null` atau [RamadanPlanTiming.none]: tidak dirender.
class RamadanPlannerContextBanner extends StatefulWidget {
  static const Key bannerKey = ValueKey('ramadan_planner_context_banner');
  static const Key afterBannerKey = ValueKey('ramadan_planner_banner_after');
  static const Key duringBannerKey = ValueKey('ramadan_planner_banner_during');
  static const Key adjustCtaKey = ValueKey('ramadan_planner_adjust_cta');
  static const Key dummySwitchKey = ValueKey('ramadan_planner_dummy_switch');
  static const Key closeButtonKey = ValueKey('ramadan_planner_banner_close');
  static const Key khatamBadgeKey = ValueKey('ramadan_planner_badge_khatam');
  static const Key presenceBadgeKey = ValueKey(
    'ramadan_planner_badge_presence',
  );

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
  // Dummy switch sementara untuk pratinjau mode "lewat Ramadan"; akan dihapus
  // setelah desain disetujui.
  bool _showAfterPreview = false;

  /// Menandai banner `duringRamadan` untuk [plan] sebagai ditutup selama sesi
  /// berjalan.
  void _dismissForPlan(KhatamPlan plan) {
    final key = RamadanPlannerContextBanner._dismissKeyFor(plan);
    final current = RamadanPlannerContextBanner._dismissedKeys.value;
    if (current.contains(key)) return;
    RamadanPlannerContextBanner._dismissedKeys.value = {...current, key};
  }

  Widget _dummySwitch(
    BuildContext context, {
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Transform.scale(
      scale: 0.72,
      child: Switch.adaptive(
        key: RamadanPlannerContextBanner.dummySwitchKey,
        value: value,
        activeTrackColor: context.colors.accent,
        onChanged: onChanged,
      ),
    );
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
              if (_showAfterPreview) {
                return Padding(
                  key: RamadanPlannerContextBanner.bannerKey,
                  padding: widget.margin,
                  child: _AfterRamadanBannerCard(
                    plan: activePlan,
                    previewTargetDate: RamadanPlanTimingWindow.end.add(
                      const Duration(days: 30),
                    ),
                    onAdjustPlan:
                        widget.onAdjustPlan ??
                        () => AppNavigator.openCreatePlan(
                          context: context,
                          ramadanFlow: true,
                        ),
                    previewSwitch: _dummySwitch(
                      context,
                      value: true,
                      onChanged: (_) =>
                          setState(() => _showAfterPreview = false),
                    ),
                  ),
                );
              }
              return Padding(
                key: RamadanPlannerContextBanner.bannerKey,
                padding: widget.margin,
                child: _DuringRamadanBannerCard(
                  plan: activePlan,
                  onDismiss: () => _dismissForPlan(activePlan),
                  dummySwitchValue: false,
                  onDummySwitchChanged: (value) =>
                      setState(() => _showAfterPreview = value),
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

/// Banner full-bleed bernuansa hangat lembut saat target rencana jatuh
/// setelah Ramadan 1448 H, menyorot dua lencana Ramadan besar serta tombol
/// untuk menyesuaikan jadwal ke akhir Ramadan.
class _AfterRamadanBannerCard extends StatelessWidget {
  static const double _badgeSize = 52.0;

  final KhatamPlan plan;
  final VoidCallback onAdjustPlan;
  final DateTime? previewTargetDate;
  final Widget? previewSwitch;

  const _AfterRamadanBannerCard({
    required this.plan,
    required this.onAdjustPlan,
    this.previewTargetDate,
    this.previewSwitch,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final presenceTrophy = milestoneTrophyByCode('ramadan_presence_2027');
    final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');
    final targetShort = formatLocalizedShortDate(
      context,
      previewTargetDate ?? plan.targetDate,
    );
    final ramadanEndShort = formatLocalizedShortDate(
      context,
      RamadanPlanTimingWindow.end,
    );

    return Container(
      key: RamadanPlannerContextBanner.afterBannerKey,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: isDark ? 0.55 : 0.62),
        border: Border(
          bottom: BorderSide(color: colors.edgeSoft, width: 1.0),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'RAMADAN 1448 H',
                  style: typography.caption.copyWith(
                    color: ornament.gold,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              ?previewSwitch,
            ],
          ),
          const SizedBox(height: 6.0),
          Text(
            l10n.ramadanPlannerAfterHeading,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            l10n.ramadanPlannerAfterMotivation,
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 13.0,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10.0),
          Text(
            l10n.ramadanPlannerAfterDatesSummary(targetShort, ramadanEndShort),
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16.0),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _VerticalBadgeCard(
                    key: RamadanPlannerContextBanner.presenceBadgeKey,
                    trophy: presenceTrophy,
                    label: l10n.ramadanCollectionPresenceTitle,
                    description: l10n.ramadanCreateBadgeAfterDesc,
                    badgeSize: _badgeSize,
                    backgroundColor: colors.surface,
                    borderColor: colors.edgeSoft,
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: _VerticalBadgeCard(
                    key: RamadanPlannerContextBanner.khatamBadgeKey,
                    trophy: khatamTrophy,
                    label: l10n.ramadanCollectionKhatamTitle,
                    description: l10n.ramadanCreateBadgeDuringDesc,
                    badgeSize: _badgeSize,
                    backgroundColor: colors.surface,
                    borderColor: colors.edgeSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16.0),
          _RamadanPillCta(
            buttonKey: RamadanPlannerContextBanner.adjustCtaKey,
            label: l10n.ramadanPlannerAfterCtaRamadan,
            onTap: onAdjustPlan,
          ),
        ],
      ),
    );
  }
}

/// Banner full-bleed bernuansa zamrud lembut saat target rencana aktif jatuh
/// di dalam Ramadan 1448 H, disertai sorotan [TrophyBadge] besar, tombol tutup
/// halus di pojok kanan atas, dan tombol dummy CTA.
class _DuringRamadanBannerCard extends StatelessWidget {
  static const double _badgeSize = 58.0;

  final KhatamPlan plan;
  final VoidCallback onDismiss;
  final bool dummySwitchValue;
  final ValueChanged<bool> onDummySwitchChanged;

  const _DuringRamadanBannerCard({
    required this.plan,
    required this.onDismiss,
    required this.dummySwitchValue,
    required this.onDummySwitchChanged,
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

    return Container(
      key: RamadanPlannerContextBanner.duringBannerKey,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: isDark ? 0.55 : 0.62),
        border: Border(
          bottom: BorderSide(color: colors.edgeSoft, width: 1.0),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 8.0, 18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RAMADAN 1448 H',
                        style: typography.caption.copyWith(
                          color: ornament.emerald,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        l10n.ramadanPlannerDuringHeading,
                        style: typography.heading.copyWith(
                          color: colors.ink,
                          fontSize: 17.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Transform.scale(
                scale: 0.72,
                child: Switch.adaptive(
                  key: RamadanPlannerContextBanner.dummySwitchKey,
                  value: dummySwitchValue,
                  activeTrackColor: colors.accent,
                  onChanged: onDummySwitchChanged,
                ),
              ),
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
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6.0),
                Text(
                  l10n.ramadanPlannerDuringMotivation,
                  style: typography.body.copyWith(
                    color: colors.body,
                    fontSize: 13.0,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  l10n.ramadanPlannerTargetDateValue(targetShort),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16.0),
                _DuringBadgeShowcase(
                  key: RamadanPlannerContextBanner.khatamBadgeKey,
                  trophy: khatamTrophy,
                  label: l10n.ramadanCollectionKhatamTitle,
                  description: l10n.ramadanCreateBadgeDuringDesc,
                  badgeSize: _badgeSize,
                  backgroundColor: colors.surface,
                  borderColor: colors.edgeSoft,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel sorotan lencana utama pada banner `duringRamadan` berisi [TrophyBadge]
/// besar, label lencana jelas, serta ilustrasi vektor selebratif yang aman di
/// lebar 320dp + skala teks 1.3x.
class _DuringBadgeShowcase extends StatelessWidget {
  final MilestoneTrophy? trophy;
  final String label;
  final String description;
  final double badgeSize;
  final Color backgroundColor;
  final Color borderColor;
  final bool isDark;

  const _DuringBadgeShowcase({
    super.key,
    required this.trophy,
    required this.label,
    required this.description,
    required this.badgeSize,
    required this.backgroundColor,
    required this.borderColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14.0, sigmaY: 14.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 14.0,
            vertical: 12.0,
          ),
          decoration: BoxDecoration(
            color: backgroundColor.withValues(alpha: isDark ? 0.42 : 0.55),
            borderRadius: BorderRadius.circular(16.0),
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
                const SizedBox(width: 12.0),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.15,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      description,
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
        ),
      ),
    );
  }
}

/// Kartu lencana vertikal ringkas untuk menampilkan [TrophyBadge] besar beserta
/// judulnya berdampingan pada banner `afterRamadan`.
class _VerticalBadgeCard extends StatelessWidget {
  final MilestoneTrophy? trophy;
  final String label;
  final String description;
  final double badgeSize;
  final Color backgroundColor;
  final Color borderColor;

  const _VerticalBadgeCard({
    super.key,
    required this.trophy,
    required this.label,
    required this.description,
    required this.badgeSize,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14.0, sigmaY: 14.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: backgroundColor.withValues(alpha: isDark ? 0.42 : 0.55),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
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
                const SizedBox(height: 8.0),
              ],
              Text(
                label,
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                description,
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol pill zamrud (>=48dp) pada banner `afterRamadan` untuk menyesuaikan
/// target khatam ke bulan Ramadan.
class _RamadanPillCta extends StatelessWidget {
  static const double _pillRadius = 999.0;

  final Key buttonKey;
  final String label;
  final VoidCallback onTap;

  const _RamadanPillCta({
    required this.buttonKey,
    required this.label,
    required this.onTap,
  });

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
            key: buttonKey,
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
