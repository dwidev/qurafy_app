import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/design_system/trophy_palette.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../data/datasources/billing_service.dart';
import '../cubit/purchase_cubit.dart';
import '../cubit/purchase_state.dart';
import '../purchase_reconciler.dart';

/// Satu opsi nominal pembelian dalam aplikasi (IAP) untuk mendukung Qurafy.
class SupportContributionOption {
  final String id;
  final String title;
  final String digitsLabel;
  final int amountValue;

  /// Harga resmi dari Play; bila null (belum termuat), pakai digit lokal.
  final String? storePrice;

  const SupportContributionOption({
    required this.id,
    required this.title,
    required this.digitsLabel,
    required this.amountValue,
    this.storePrice,
  });

  String get formattedAmount => 'Rp$digitsLabel';

  String get displayAmount => storePrice ?? formattedAmount;

  SupportContributionOption withStorePrice(String price) =>
      SupportContributionOption(
        id: id,
        title: title,
        digitsLabel: digitsLabel,
        amountValue: amountValue,
        storePrice: price,
      );
}

/// Daftar tier dukungan dengan label lokal. Harga resmi diisi dari Play oleh
/// [SupportQurafyCheckoutPage]; digit di sini hanya label fallback.
List<SupportContributionOption> supportContributionOptions(
  BuildContext context,
) {
  final l10n = context.l10n;
  return [
    SupportContributionOption(
      id: 'qurafy_support_19k',
      title: l10n.subSupportTier1,
      digitsLabel: '19.000',
      amountValue: 19000,
    ),
    SupportContributionOption(
      id: 'qurafy_support_39k',
      title: l10n.subSupportTier2,
      digitsLabel: '39.000',
      amountValue: 39000,
    ),
    SupportContributionOption(
      id: 'qurafy_support_79k',
      title: l10n.subSupportTier3,
      digitsLabel: '79.000',
      amountValue: 79000,
    ),
    SupportContributionOption(
      id: 'qurafy_support_149k',
      title: l10n.subSupportTier4,
      digitsLabel: '149.000',
      amountValue: 149000,
    ),
    SupportContributionOption(
      id: 'qurafy_support_299k',
      title: l10n.subSupportTier5,
      digitsLabel: '299.000',
      amountValue: 299000,
    ),
    SupportContributionOption(
      id: 'qurafy_support_499k',
      title: l10n.subSupportTier6,
      digitsLabel: '499.000',
      amountValue: 499000,
    ),
  ];
}

/// Layar "Dukung Qurafy" dengan hero foto ber-parallax bergaya senada
/// `ProPromotionPage`, pratinjau medali permata emas `Pendukung Qurafy`,
/// dan kisi nominal langsung ke In-App Purchase tanpa tombol bawah.
class SupportQurafyPage extends StatefulWidget {
  final List<SupportContributionOption>? options;
  final Future<void> Function(SupportContributionOption option)? onPurchaseTap;

  const SupportQurafyPage({super.key, this.options, this.onPurchaseTap});

  @override
  State<SupportQurafyPage> createState() => _SupportQurafyPageState();
}

class _SupportQurafyPageState extends State<SupportQurafyPage> {
  String? _purchasingId;

  List<SupportContributionOption> _localizedOptions(BuildContext context) =>
      supportContributionOptions(context);

  String _storeLabel(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS
        ? 'App Store'
        : 'Google Play';
  }

  void _closePage() {
    if (context.canPop()) {
      context.pop();
    }
  }

  Future<void> _handleTierTap(
    BuildContext innerContext,
    SupportContributionOption option,
  ) async {
    if (_purchasingId != null) return;
    HapticFeedback.lightImpact();

    final customHandler = widget.onPurchaseTap;
    if (customHandler != null) {
      setState(() {
        _purchasingId = option.id;
      });
      try {
        await customHandler(option);
      } finally {
        if (mounted) {
          setState(() {
            _purchasingId = null;
          });
        }
      }
      return;
    }

    final store = _storeLabel(innerContext);
    QfSnackBar.show(
      innerContext,
      innerContext.l10n.subSupportOpeningPayment(
        option.title,
        option.formattedAmount,
        store,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (darkContext) {
          final colors = darkContext.colors;
          final typo = darkContext.typography;
          final l10n = darkContext.l10n;
          final store = _storeLabel(darkContext);
          final resolvedOptions =
              widget.options ?? _localizedOptions(darkContext);

          return Scaffold(
            backgroundColor: colors.paper,
            body: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                _SupportParallaxSliverAppBar(onClose: _closePage),
                SliverToBoxAdapter(
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        QurafySpacing.space5,
                        QurafySpacing.space4,
                        QurafySpacing.space5,
                        QurafySpacing.space8,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _ExclusiveBadgeBanner(),
                              const SizedBox(height: QurafySpacing.space6),
                              QfSectionLabel(l10n.subSupportSectionTitle),
                              const SizedBox(height: QurafySpacing.space3),
                              Builder(
                                builder: (scaffoldBodyContext) =>
                                    _SupportNominalGrid(
                                      options: resolvedOptions,
                                      purchasingId: _purchasingId,
                                      onSelect: (option) => _handleTierTap(
                                        scaffoldBodyContext,
                                        option,
                                      ),
                                    ),
                              ),
                              const SizedBox(height: QurafySpacing.space5),
                              Text(
                                l10n.subSupportFooter(store),
                                style: typo.caption.copyWith(
                                  fontSize: 12.0,
                                  color: colors.faint,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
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

/// `SliverAppBar` penuh dengan foto pembaca Arab (`hero-arab-mobile.jpg`)
/// ber-efek parallax yang memendek halus menjadi bilah ringkas saat digulir.
class _SupportParallaxSliverAppBar extends StatelessWidget {
  final VoidCallback onClose;

  const _SupportParallaxSliverAppBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final topInset = MediaQuery.paddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final collapsedToolbarHeight = 64.0 * textScale.clamp(1.0, 1.35);
    final extraCopyRoom = ((textScale - 1.0).clamp(0.0, 1.2)) * 120.0;
    final expandedContentHeight =
        (screenHeight * 0.45).clamp(325.0, 400.0) + extraCopyRoom;
    final maxExtent = topInset + expandedContentHeight;
    final minExtent = topInset + collapsedToolbarHeight;

    return SliverAppBar(
      pinned: true,
      stretch: !disableAnimations,
      automaticallyImplyLeading: false,
      backgroundColor: colors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0.0,
      scrolledUnderElevation: 0.0,
      toolbarHeight: collapsedToolbarHeight,
      collapsedHeight: collapsedToolbarHeight,
      expandedHeight: expandedContentHeight,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: QurafySpacing.space2),
          child: _SupportCloseButton(onPressed: onClose),
        ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final currentHeight = constraints.biggest.height;
          final delta = (maxExtent - minExtent).clamp(1.0, double.infinity);
          final expandRatio = ((currentHeight - minExtent) / delta).clamp(
            0.0,
            1.0,
          );
          final collapseRatio = 1.0 - expandRatio;
          final expandedLeadOpacity = ((expandRatio - 0.30) / 0.70).clamp(
            0.0,
            1.0,
          );
          final collapsedBarOpacity = ((collapseRatio - 0.62) / 0.38).clamp(
            0.0,
            1.0,
          );
          final borderOpacity = ((collapseRatio - 0.85) / 0.15).clamp(0.0, 1.0);

          return Stack(
            fit: StackFit.expand,
            children: [
              FlexibleSpaceBar(
                collapseMode: disableAnimations
                    ? CollapseMode.pin
                    : CollapseMode.parallax,
                stretchModes: disableAnimations
                    ? const <StretchMode>[]
                    : const <StretchMode>[StretchMode.zoomBackground],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 74.0 + extraCopyRoom),
                      child: Image.asset(
                        'assets/images/hero-arab-mobile.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.0, -0.30),
                        semanticLabel: context.l10n.subSupportHeroSemantics,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.paper.withValues(alpha: 0.28),
                            Colors.transparent,
                            colors.paper.withValues(alpha: 0.88),
                            colors.paper,
                          ],
                          stops: const [0.0, 0.28, 0.64, 0.80],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (collapseRatio > 0.0)
                IgnorePointer(
                  child: ColoredBox(
                    color: colors.paper.withValues(alpha: collapseRatio * 0.94),
                  ),
                ),
              if (expandedLeadOpacity > 0.0)
                Positioned(
                  left: QurafySpacing.space5,
                  right: QurafySpacing.space5,
                  bottom: QurafySpacing.space3,
                  child: IgnorePointer(
                    ignoring: expandedLeadOpacity < 0.2,
                    child: Opacity(
                      opacity: expandedLeadOpacity,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480.0),
                          child: const _ExpandedSupportHeroCopy(),
                        ),
                      ),
                    ),
                  ),
                ),
              if (collapsedBarOpacity > 0.0)
                Positioned(
                  top: topInset,
                  left: QurafySpacing.space5,
                  right: 64.0,
                  height: collapsedToolbarHeight,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: collapsedBarOpacity,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _QurafyBrandRow(
                                logoSize: 17.0,
                                fontSize: 14.5,
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                context.l10n.subSupportHeadline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typo.label.copyWith(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (borderOpacity > 0.0)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: colors.edgeSoft.withValues(alpha: borderOpacity),
                      child: const SizedBox(height: 1.0),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Baris identitas merek Qurafy (logo `assets/logo.png` + wordmark Lora).
class _QurafyBrandRow extends StatelessWidget {
  final double logoSize;
  final double fontSize;

  const _QurafyBrandRow({required this.logoSize, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/logo.png',
          width: logoSize,
          height: logoSize,
          filterQuality: FilterQuality.medium,
          cacheWidth: (logoSize * 3.0).round(),
        ),
        const SizedBox(width: 7.0),
        Text(
          'Qurafy',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typo.fontVoice.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: colors.ink,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

/// Susunan wordmark berlogo, judul, dan kalimat pengantar di puncak foto hero.
class _ExpandedSupportHeroCopy extends StatelessWidget {
  const _ExpandedSupportHeroCopy();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _QurafyBrandRow(logoSize: 22.0, fontSize: 16.5),
        const SizedBox(height: QurafySpacing.space2 + 2.0),
        Text(
          context.l10n.subSupportHeadline,
          style: typo.heading.copyWith(
            fontSize: 23.0,
            fontWeight: FontWeight.w700,
            color: colors.ink,
            height: 1.22,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          context.l10n.subSupportSubheadline,
          style: typo.body.copyWith(
            fontSize: 13.5,
            color: colors.muted,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

/// Tombol tutup bundar ringkas (visual 32dp, area sentuh penuh 48x48dp).
class _SupportCloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SupportCloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: context.l10n.subSupportCloseSemantics,
      child: Tooltip(
        message: context.l10n.commonClose,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            width: 48.0,
            height: 48.0,
            child: Center(
              child: Material(
                color: colors.paper.withValues(alpha: 0.62),
                shape: CircleBorder(
                  side: BorderSide(
                    color: colors.faint.withValues(alpha: 0.65),
                    width: 1.0,
                  ),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  child: SizedBox(
                    width: 32.0,
                    height: 32.0,
                    child: Icon(LucideIcons.x, size: 15.0, color: colors.body),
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

/// Kartu ringkas di atas satu-satunya `QfPlanSurface` layar yang menampilkan
/// medali permata emas `Pendukung Qurafy` beranimasi putar 3D dan sapuan kilau.
class _ExclusiveBadgeBanner extends StatefulWidget {
  const _ExclusiveBadgeBanner();

  @override
  State<_ExclusiveBadgeBanner> createState() => _ExclusiveBadgeBannerState();
}

class _ExclusiveBadgeBannerState extends State<_ExclusiveBadgeBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _revealController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );

  @override
  void initState() {
    super.initState();
    _revealController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  void _replaySpin() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    HapticFeedback.selectionClick();
    _revealController.forward(from: 0.14);
  }

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return QfPlanSurface(
      padding: EdgeInsets.zero,
      radius: 18.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.0),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _replaySpin,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18.0,
              vertical: 17.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _revealController,
                  builder: (context, _) {
                    final raw = reduceMotion ? 1.0 : _revealController.value;
                    final progress = ((raw - 0.14) / 0.86).clamp(0.0, 1.0);
                    return _SpinningGoldMedal(progress: progress);
                  },
                ),
                const SizedBox(width: 14.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.subSupportBadgeTitle,
                        style: typo.body.copyWith(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3.0),
                      Text(
                        context.l10n.subSupportBadgeDesc,
                        style: typo.caption.copyWith(
                          fontSize: 12.0,
                          color: Colors.white.withValues(alpha: 0.68),
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Medali permata emas yang mekar, berputar 3D satu putaran penuh pada sumbu Y,
/// lalu memantulkan sapuan kilau cahaya tanpa latar sinar tambahan.
class _SpinningGoldMedal extends StatelessWidget {
  final double progress;

  const _SpinningGoldMedal({required this.progress});

  @override
  Widget build(BuildContext context) {
    final spin = Curves.easeOutCubic.transform(
      (progress / 0.72).clamp(0.0, 1.0),
    );
    final scale =
        0.72 +
        0.28 * Curves.easeOutBack.transform((progress / 0.62).clamp(0.0, 1.0));
    final shine = ((progress - 0.54) / 0.46).clamp(0.0, 1.0);

    Widget medal = const _GoldSupporterGemMedal();
    if (shine > 0.0 && shine < 1.0) {
      medal = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(-1.6 + shine * 3.2, -1.0),
          end: Alignment(-0.6 + shine * 3.2, 1.0),
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.58 * (1.0 - shine)),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bounds),
        child: medal,
      );
    }

    return SizedBox(
      width: 48.0,
      height: 55.0,
      child: Transform.scale(
        scale: scale,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0016)
            ..rotateY(2.0 * math.pi * spin),
          child: medal,
        ),
      ),
    );
  }
}

/// Pratinjau medali permata emas (`TrophyTier.legendary` gem) selaras dengan
/// lencana `Pendukung Qurafy` di halaman Pencapaian.
class _GoldSupporterGemMedal extends StatelessWidget {
  const _GoldSupporterGemMedal();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48.0,
      height: 55.0,
      child: CustomPaint(
        painter: const _GoldSupporterGemPainter(),
        child: Center(
          child: Icon(
            LucideIcons.heartHandshake,
            size: 17.5,
            color: Colors.white,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.55),
                offset: const Offset(0.0, 1.0),
                blurRadius: 2.5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pelukis siluet permata berfaset emas dengan palet resmi `TrophyPalette.legendary`.
class _GoldSupporterGemPainter extends CustomPainter {
  const _GoldSupporterGemPainter();

  Path _gemPath(Size size, {double inset = 0.0}) {
    final sx = size.width / 52.0;
    final sy = size.height / 60.0;
    return Path()
      ..moveTo((18.0 + inset * 0.4) * sx, (5.0 + inset) * sy)
      ..lineTo((34.0 - inset * 0.4) * sx, (5.0 + inset) * sy)
      ..lineTo((47.0 - inset) * sx, (17.0 + inset * 0.5) * sy)
      ..lineTo((47.0 - inset) * sx, (43.0 - inset * 0.5) * sy)
      ..lineTo((34.0 - inset * 0.4) * sx, (55.0 - inset) * sy)
      ..lineTo((18.0 + inset * 0.4) * sx, (55.0 - inset) * sy)
      ..lineTo((5.0 + inset) * sx, (43.0 - inset * 0.5) * sy)
      ..lineTo((5.0 + inset) * sx, (17.0 + inset * 0.5) * sy)
      ..close();
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();
    canvas.drawPath(path, Paint()..color = TrophyPalette.legendaryRim);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _gemPath(size);
    final inner = _gemPath(size, inset: 5.5);
    final rect = Offset.zero & size;

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [TrophyPalette.legendaryStart, TrophyPalette.legendaryEnd],
      ).createShader(rect);
    canvas.drawPath(outer, fillPaint);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          TrophyPalette.legendaryRim,
          TrophyPalette.legendaryStart.withValues(alpha: 0.35),
        ],
      ).createShader(rect);
    canvas.drawPath(outer, rimPaint);

    final facetPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = TrophyPalette.legendaryRim.withValues(alpha: 0.42);
    canvas.drawPath(inner, facetPaint);

    final sx = size.width / 52.0;
    final sy = size.height / 60.0;
    canvas.drawLine(
      Offset(5.0 * sx, 17.0 * sy),
      Offset(10.5 * sx, 19.8 * sy),
      facetPaint,
    );
    canvas.drawLine(
      Offset(47.0 * sx, 17.0 * sy),
      Offset(41.5 * sx, 19.8 * sy),
      facetPaint,
    );
    canvas.drawLine(
      Offset(47.0 * sx, 43.0 * sy),
      Offset(41.5 * sx, 40.2 * sy),
      facetPaint,
    );
    canvas.drawLine(
      Offset(5.0 * sx, 43.0 * sy),
      Offset(10.5 * sx, 40.2 * sy),
      facetPaint,
    );
    _drawSparkle(canvas, Offset(39.0 * sx, 15.5 * sy), 2.4 * sx);
  }

  @override
  bool shouldRepaint(covariant _GoldSupporterGemPainter oldDelegate) => false;
}

/// Kisi dua kolom responsif untuk pilihan nominal yang bebas potong teks pada
/// ukuran huruf sistem besar.
class _SupportNominalGrid extends StatelessWidget {
  static const double _kSpacing = 12.0;

  final List<SupportContributionOption> options;
  final String? purchasingId;
  final ValueChanged<SupportContributionOption> onSelect;

  const _SupportNominalGrid({
    required this.options,
    required this.purchasingId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn = constraints.maxWidth < 260.0;
        if (singleColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(height: _kSpacing),
                _NominalGridTile(
                  option: options[i],
                  isPurchasing: purchasingId == options[i].id,
                  enabled: purchasingId == null,
                  onTap: () => onSelect(options[i]),
                ),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < options.length; i += 2) {
          if (i > 0) {
            rows.add(const SizedBox(height: _kSpacing));
          }
          final first = options[i];
          final second = i + 1 < options.length ? options[i + 1] : null;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _NominalGridTile(
                      option: first,
                      isPurchasing: purchasingId == first.id,
                      enabled: purchasingId == null,
                      onTap: () => onSelect(first),
                    ),
                  ),
                  const SizedBox(width: _kSpacing),
                  Expanded(
                    child: second != null
                        ? _NominalGridTile(
                            option: second,
                            isPurchasing: purchasingId == second.id,
                            enabled: purchasingId == null,
                            onTap: () => onSelect(second),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

/// Satu ubin dukungan minimalis: judul tingkat singkat di atas dan nominal
/// tabular tegas di bawah, langsung memicu pembelian saat diketuk.
class _NominalGridTile extends StatelessWidget {
  final SupportContributionOption option;
  final bool isPurchasing;
  final bool enabled;
  final VoidCallback onTap;

  const _NominalGridTile({
    required this.option,
    required this.isPurchasing,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Semantics(
      button: true,
      enabled: enabled,
      label: '${option.title}, ${option.displayAmount}',
      child: QfSurfaceCard(
        radius: 18.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18.0),
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18.0, 15.0, 15.0, 18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          option.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typo.caption.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: colors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      if (isPurchasing)
                        SizedBox(
                          width: 14.0,
                          height: 14.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: colors.muted,
                          ),
                        )
                      else
                        Icon(
                          LucideIcons.arrowUpRight,
                          size: 14.5,
                          color: colors.faint,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18.0),
                  if (option.storePrice != null)
                    Text(
                      option.storePrice!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typo.heading.copyWith(
                        fontSize: 20.5,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                        letterSpacing: -0.5,
                        height: 1.1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Rp',
                          style: typo.caption.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(width: 2.5),
                        Flexible(
                          child: Text(
                            option.digitsLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typo.heading.copyWith(
                              fontSize: 20.5,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              letterSpacing: -0.5,
                              height: 1.1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Route checkout "Dukung Qurafy": memuat harga tier dari Play lalu memakai
/// `PurchaseCubit` untuk meluncurkan pembelian consumable. Verifikasi tetap
/// milik `PurchaseReconciler` lewat purchaseStream yang sama.
class SupportQurafyCheckoutPage extends StatefulWidget {
  final BillingService? billing;
  final PurchaseCubit? purchaseCubit;
  final PurchaseReconciler? reconciler;

  const SupportQurafyCheckoutPage({
    super.key,
    this.billing,
    this.purchaseCubit,
    this.reconciler,
  });

  @override
  State<SupportQurafyCheckoutPage> createState() =>
      _SupportQurafyCheckoutPageState();
}

class _SupportQurafyCheckoutPageState extends State<SupportQurafyCheckoutPage> {
  late final BillingService _billing;
  late final PurchaseCubit _cubit;
  late final PurchaseReconciler _reconciler;
  late final bool _ownsCubit;
  List<SupportContributionOption>? _options;
  bool _handledSuccess = false;
  bool _loadStarted = false;

  @override
  void initState() {
    super.initState();
    _billing = widget.billing ?? getIt<BillingService>();
    final provided = widget.purchaseCubit;
    _ownsCubit = provided == null;
    _cubit = provided ?? getIt<PurchaseCubit>();
    _reconciler = widget.reconciler ?? getIt<PurchaseReconciler>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadStarted) return;
    _loadStarted = true;
    _loadOptions();
    // Bersihkan sisa owned dari sesi sebelumnya tanpa menahan render.
    unawaited(_reconciler.clearOwnedSupportPurchases());
  }

  Future<void> _loadOptions() async {
    final all = supportContributionOptions(context);
    try {
      final products = await _billing.querySupportProducts(
        all.map((option) => option.id).toSet(),
      );
      final priceById = {
        for (final product in products) product.productId: product.price,
      };
      if (!mounted) return;
      setState(() {
        _options = [
          for (final option in all)
            if (priceById[option.id] != null)
              option.withStorePrice(priceById[option.id]!),
        ];
      });
    } on BillingException {
      // Detail tidak termuat: sembunyikan tier alih-alih memakai harga palsu.
      if (!mounted) return;
      setState(() => _options = const []);
    }
  }

  @override
  void dispose() {
    if (_ownsCubit) _cubit.close();
    super.dispose();
  }

  void _onPurchaseState(BuildContext context, PurchaseState state) {
    switch (state.status) {
      case PurchaseStatus.success:
        if (_handledSuccess) return;
        _handledSuccess = true;
        QfSnackBar.success(context, context.l10n.subSupportThanks);
      case PurchaseStatus.canceled:
        // Pengguna menutup lembar Play: bukan error, cukup diam.
        break;
      case PurchaseStatus.error:
        QfSnackBar.error(
          context,
          state.message.isEmpty ? context.l10n.errorGeneric : state.message,
        );
      case PurchaseStatus.idle:
      case PurchaseStatus.loading:
      case PurchaseStatus.purchasing:
      case PurchaseStatus.pending:
      case PurchaseStatus.verifying:
      case PurchaseStatus.restoredNothing:
      case PurchaseStatus.alreadyOwned:
        break;
    }
  }

  /// Pembelian berikutnya pada halaman yang sama harus menampilkan ucapan
  /// terima kasih lagi, jadi penanda success direset saat user memilih tier.
  Future<void> _buy(SupportContributionOption option) {
    _handledSuccess = false;
    return _cubit.buyConsumable(option.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PurchaseCubit, PurchaseState>(
      bloc: _cubit,
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onPurchaseState,
      child: SupportQurafyPage(
        options: _options ?? const [],
        onPurchaseTap: _buy,
      ),
    );
  }
}
