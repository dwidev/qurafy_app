import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/widgets/overlays/qf_blur_overlay.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../../../ramadan/domain/entities/ramadan_plan_timing.dart';
import '../../../ramadan/presentation/state/ramadan_preview_mode.dart';
import '../../domain/entities/khatam_plan.dart';

/// Overlay Ramadan di [KhatamPlanPage] untuk rencana khatam aktif.
///
/// Tampil sebagai overlay blur satu kali per pengguna/rencana saat tema
/// Ramadan aktif dan [plan] bersinggungan dengan Ramadan 1448 H:
/// - Varian khatam di bulan Ramadan: dua lencana eksklusif (Ramadan 1448 H dan
///   Khatam Ramadan 1448 H) berjajar horizontal di tengah.
/// - Varian khatam lewat Ramadan: satu lencana (Ramadan 1448 H).
///
/// Dilengkapi info lencana eksklusif, tombol tutup, switch dummy pratinjau
/// varian, dan tombol teks "Mulai perjalanan". Overlay tampil setiap kali
/// pengguna masuk ke Khatam Planner (bukan banner inline).
class RamadanPlannerContextBanner extends StatefulWidget {
  static const Key bannerKey = ValueKey('ramadan_planner_context_banner');
  static const Key afterBannerKey = ValueKey('ramadan_planner_banner_after');
  static const Key duringBannerKey = ValueKey('ramadan_planner_banner_during');
  static const Key startJourneyKey = ValueKey('ramadan_planner_start_journey');
  static const Key adjustKhatamKey = ValueKey('ramadan_planner_adjust_khatam');
  static const Key dummySwitchKey = ValueKey('ramadan_planner_dummy_switch');
  static const Key closeButtonKey = ValueKey('ramadan_planner_banner_close');
  static const Key khatamBadgeKey = ValueKey('ramadan_planner_badge_khatam');
  static const Key presenceBadgeKey = ValueKey(
    'ramadan_planner_badge_presence',
  );

  static final ValueNotifier<int> _plannerEntryTick = ValueNotifier<int>(0);

  /// Memberi tahu overlay bahwa pengguna baru saja masuk kembali ke tab
  /// Khatam Planner sehingga overlay dapat tampil lagi.
  static void notifyPlannerEntry() {
    _plannerEntryTick.value++;
  }

  /// Dipertahankan untuk kompatibilitas pengujian; overlay tidak lagi
  /// menyimpan status tutup lintas kunjungan halaman.
  static void resetDismissed() {}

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
  bool _showing = false;
  bool _dismissedThisVisit = false;

  @override
  void initState() {
    super.initState();
    RamadanPreviewMode.instance.addListener(_scheduleMaybeShow);
    RamadanPlannerContextBanner._plannerEntryTick.addListener(
      _onPlannerEntered,
    );
    _scheduleMaybeShow();
  }

  void _onPlannerEntered() {
    _dismissedThisVisit = false;
    _scheduleMaybeShow();
  }

  @override
  void didUpdateWidget(covariant RamadanPlannerContextBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan?.id != widget.plan?.id ||
        oldWidget.plan?.targetDate != widget.plan?.targetDate) {
      _dismissedThisVisit = false;
      _scheduleMaybeShow();
    }
  }

  @override
  void dispose() {
    RamadanPreviewMode.instance.removeListener(_scheduleMaybeShow);
    RamadanPlannerContextBanner._plannerEntryTick.removeListener(
      _onPlannerEntered,
    );
    super.dispose();
  }

  void _scheduleMaybeShow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShow();
    });
  }

  Future<void> _maybeShow() async {
    if (!mounted ||
        _showing ||
        _dismissedThisVisit ||
        !RamadanPreviewMode.instance.isEnabled) {
      return;
    }
    final plan = widget.plan;
    if (plan == null) return;
    final timing = RamadanPlanTiming.resolve(
      startDate: plan.startDate,
      targetDate: plan.targetDate,
    );
    if (timing == RamadanPlanTiming.none) return;
    _showing = true;

    await QfBlurOverlay.show<void>(
      context,
      semanticsLabel: context.l10n.ramadanOverlayInfo,
      child: _RamadanPlannerOverlay(
        plan: plan,
        initialAfter: timing == RamadanPlanTiming.afterRamadan,
        onAdjustPlan:
            widget.onAdjustPlan ??
            () {
              if (mounted) {
                AppNavigator.openCreatePlan(
                  context: context,
                  ramadanFlow: true,
                );
              }
            },
      ),
    );
    _showing = false;
    if (!mounted) return;
    _dismissedThisVisit = true;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Isi overlay: info lencana eksklusif, judul varian, lencana besar berjajar
/// horizontal di tengah, tombol teks "Mulai perjalanan", tombol tutup, dan
/// switch dummy pengubah varian.
class _RamadanPlannerOverlay extends StatefulWidget {
  final KhatamPlan plan;
  final bool initialAfter;
  final VoidCallback onAdjustPlan;

  const _RamadanPlannerOverlay({
    required this.plan,
    required this.initialAfter,
    required this.onAdjustPlan,
  });

  @override
  State<_RamadanPlannerOverlay> createState() => _RamadanPlannerOverlayState();
}

class _RamadanPlannerOverlayState extends State<_RamadanPlannerOverlay> {
  static const double _badgeSize = 88.0;

  late bool _after = widget.initialAfter;

  void _close() => Navigator.of(context).pop();

  void _handleAdjust() {
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onAdjustPlan();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (context) {
          final colors = context.colors;
          final typography = context.typography;
          final l10n = context.l10n;
          final presenceTrophy = milestoneTrophyByCode('ramadan_presence_2027');
          final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');

          return Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 40.0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420.0),
                          child: Column(
                            key: _after
                                ? RamadanPlannerContextBanner.afterBannerKey
                                : RamadanPlannerContextBanner.duringBannerKey,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _after
                                    ? l10n.ramadanCreateAfterTitle
                                    : l10n.ramadanCreateDuringTitle,
                                textAlign: TextAlign.center,
                                style: typography.heading.copyWith(
                                  color: colors.ink,
                                  fontSize: 21.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 6.0),
                              Text(
                                _after
                                    ? l10n.ramadanOverlayAfterSubtitle
                                    : l10n.ramadanOverlayDuringSubtitle,
                                textAlign: TextAlign.center,
                                style: typography.body.copyWith(
                                  color: colors.muted,
                                  fontSize: 13.5,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space5),
                              Text(
                                l10n.ramadanOverlayInfo,
                                textAlign: TextAlign.center,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14.0),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _OverlayBadge(
                                    key: RamadanPlannerContextBanner
                                        .presenceBadgeKey,
                                    trophy: presenceTrophy,
                                    label: l10n.ramadanCollectionPresenceTitle,
                                    badgeSize: _badgeSize,
                                    colors: colors,
                                    typography: typography,
                                  ),
                                  if (!_after) ...[
                                    const SizedBox(width: 20.0),
                                    _OverlayBadge(
                                      key: RamadanPlannerContextBanner
                                          .khatamBadgeKey,
                                      trophy: khatamTrophy,
                                      label:
                                          l10n.ramadanCollectionKhatamTitle,
                                      badgeSize: _badgeSize,
                                      colors: colors,
                                      typography: typography,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: QurafySpacing.space5),
                              if (_after) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: TextButton(
                                    key: RamadanPlannerContextBanner
                                        .adjustKhatamKey,
                                    onPressed: _handleAdjust,
                                    style: TextButton.styleFrom(
                                      backgroundColor: colors.ink,
                                      foregroundColor: colors.surface,
                                      minimumSize: const Size.fromHeight(50.0),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: QurafySpacing.space5,
                                        vertical: 13.0,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          999.0,
                                        ),
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.padded,
                                    ),
                                    child: Text(
                                      l10n.ramadanOverlayAdjustCta,
                                      textAlign: TextAlign.center,
                                      style: typography.label.copyWith(
                                        color: colors.surface,
                                        fontSize: 14.0,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6.0),
                              ],
                              TextButton(
                                key: RamadanPlannerContextBanner
                                    .startJourneyKey,
                                onPressed: _close,
                                style: TextButton.styleFrom(
                                  foregroundColor: colors.ink,
                                  minimumSize: const Size(88.0, 48.0),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: QurafySpacing.space4,
                                    vertical: QurafySpacing.space3,
                                  ),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      l10n.ramadanOverlayStart,
                                      style: typography.body.copyWith(
                                        color: colors.ink,
                                        fontSize: 15.0,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6.0),
                                    Icon(
                                      LucideIcons.arrowRight,
                                      size: 17.0,
                                      color: colors.ink,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: QurafySpacing.space2,
                        right: QurafySpacing.space2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.scale(
                            scale: 0.72,
                            child: Switch.adaptive(
                              key: RamadanPlannerContextBanner.dummySwitchKey,
                              value: _after,
                              activeTrackColor: colors.accent,
                              onChanged: (value) =>
                                  setState(() => _after = value),
                            ),
                          ),
                          IconButton(
                            key: RamadanPlannerContextBanner.closeButtonKey,
                            onPressed: _close,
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
                            icon: Icon(
                              LucideIcons.x,
                              size: 20.0,
                              color: colors.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OverlayBadge extends StatelessWidget {
  final MilestoneTrophy? trophy;
  final String label;
  final double badgeSize;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _OverlayBadge({
    super.key,
    required this.trophy,
    required this.label,
    required this.badgeSize,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trophy != null)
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
          const SizedBox(height: 10.0),
          Text(
            label,
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(
              color: colors.ink,
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
