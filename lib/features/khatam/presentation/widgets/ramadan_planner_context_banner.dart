import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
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
/// varian, dan tombol teks "Mulai perjalanan". Setelah ditutup, overlay tidak
/// ditampilkan lagi untuk rencana tersebut.
class RamadanPlannerContextBanner extends StatefulWidget {
  static const Key bannerKey = ValueKey('ramadan_planner_context_banner');
  static const Key afterBannerKey = ValueKey('ramadan_planner_banner_after');
  static const Key duringBannerKey = ValueKey('ramadan_planner_banner_during');
  static const Key startJourneyKey = ValueKey('ramadan_planner_start_journey');
  static const Key dummySwitchKey = ValueKey('ramadan_planner_dummy_switch');
  static const Key closeButtonKey = ValueKey('ramadan_planner_banner_close');
  static const Key khatamBadgeKey = ValueKey('ramadan_planner_badge_khatam');
  static const Key presenceBadgeKey = ValueKey(
    'ramadan_planner_badge_presence',
  );

  static final Set<String> _dismissedKeys = <String>{};
  static bool _ignorePersistedOnce = false;
  static const String _prefPrefix = 'ramadan_planner_overlay_seen_';

  /// Mengosongkan daftar overlay yang ditutup dalam sesi ini agar muncul
  /// kembali, berguna untuk pengujian dan reset pratinjau.
  static void resetDismissed() {
    _dismissedKeys.clear();
    _ignorePersistedOnce = true;
  }

  static String _dismissKeyFor(KhatamPlan plan) {
    final normalizedTarget = RamadanPlanTimingWindow.normalizeDate(
      plan.targetDate,
    );
    return '${plan.id}:${KhatamPlan.dateKey(normalizedTarget)}';
  }

  static String _prefKeyFor(KhatamPlan plan) =>
      '$_prefPrefix${_dismissKeyFor(plan).replaceAll(':', '_')}';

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
  String? _showingKey;

  @override
  void initState() {
    super.initState();
    RamadanPreviewMode.instance.addListener(_scheduleMaybeShow);
    _scheduleMaybeShow();
  }

  @override
  void didUpdateWidget(covariant RamadanPlannerContextBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan?.id != widget.plan?.id ||
        oldWidget.plan?.targetDate != widget.plan?.targetDate) {
      _scheduleMaybeShow();
    }
  }

  @override
  void dispose() {
    RamadanPreviewMode.instance.removeListener(_scheduleMaybeShow);
    super.dispose();
  }

  void _scheduleMaybeShow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShow();
    });
  }

  Future<void> _maybeShow() async {
    if (!mounted || !RamadanPreviewMode.instance.isEnabled) return;
    final plan = widget.plan;
    if (plan == null) return;
    final timing = RamadanPlanTiming.resolve(
      startDate: plan.startDate,
      targetDate: plan.targetDate,
    );
    if (timing == RamadanPlanTiming.none) return;
    final key = RamadanPlannerContextBanner._dismissKeyFor(plan);
    if (RamadanPlannerContextBanner._dismissedKeys.contains(key) ||
        _showingKey == key) {
      return;
    }

    final ignorePersisted = RamadanPlannerContextBanner._ignorePersistedOnce;
    RamadanPlannerContextBanner._ignorePersistedOnce = false;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      if (!ignorePersisted &&
          (prefs.getBool(RamadanPlannerContextBanner._prefKeyFor(plan)) ??
              false)) {
        RamadanPlannerContextBanner._dismissedKeys.add(key);
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    if (RamadanPlannerContextBanner._dismissedKeys.contains(key) ||
        _showingKey == key) {
      return;
    }
    _showingKey = key;

    await QfBlurOverlay.show<void>(
      context,
      semanticsLabel: context.l10n.ramadanOverlayInfo,
      child: _RamadanPlannerOverlay(
        plan: plan,
        initialAfter: timing == RamadanPlanTiming.afterRamadan,
      ),
    );
    if (!mounted) {
      _showingKey = null;
      return;
    }
    RamadanPlannerContextBanner._dismissedKeys.add(key);
    try {
      await prefs?.setBool(RamadanPlannerContextBanner._prefKeyFor(plan), true);
    } catch (_) {}
    _showingKey = null;
    if (mounted) setState(() {});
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

  const _RamadanPlannerOverlay({
    required this.plan,
    required this.initialAfter,
  });

  @override
  State<_RamadanPlannerOverlay> createState() => _RamadanPlannerOverlayState();
}

class _RamadanPlannerOverlayState extends State<_RamadanPlannerOverlay> {
  static const double _badgeSize = 88.0;

  late bool _after = widget.initialAfter;

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (context) {
          final colors = context.colors;
          final typography = context.typography;
          final l10n = context.l10n;
          final palette = RamadanOrnamentPalette.dark;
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
                                l10n.ramadanOverlayInfo,
                                textAlign: TextAlign.center,
                                style: typography.caption.copyWith(
                                  color: palette.gold,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space3),
                              Text(
                                _after
                                    ? l10n.ramadanCreateAfterTitle
                                    : l10n.ramadanCreateDuringTitle,
                                textAlign: TextAlign.center,
                                style: typography.heading.copyWith(
                                  color: colors.ink,
                                  fontSize: 28.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space6),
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
                              const SizedBox(height: QurafySpacing.space6),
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
