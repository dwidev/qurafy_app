import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_mini_toast.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_card_backdrop.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_share_card.dart';

import 'milestone_l10n.dart';

import 'package:qurafy_app/features/share_card/domain/constants/share_card_constants.dart';
import 'package:qurafy_app/features/share_card/presentation/services/share_card_image_service.dart';

/// Menentukan apakah trofi mendapat cahaya radiant emas penuh (tingkat
/// legendary atau bentuk puncak khusus).
bool _isLegendaryRevealTrophy(MilestoneTrophy trophy) =>
    trophy.tier == TrophyTier.legendary ||
    trophy.shape == TrophyShape.crown ||
    trophy.shape == TrophyShape.tripleCrown ||
    trophy.shape == TrophyShape.crescent ||
    trophy.shape == TrophyShape.dome ||
    trophy.shape == TrophyShape.mihrab ||
    trophy.shape == TrophyShape.lantern ||
    trophy.shape == TrophyShape.shamsa ||
    trophy.shape == TrophyShape.gate ||
    trophy.shape == TrophyShape.gem ||
    trophy.shape == TrophyShape.celestial ||
    trophy.shape == TrophyShape.ketupatKhatam ||
    trophy.shape == TrophyShape.khatamCrown ||
    trophy.shape == TrophyShape.supporterGem ||
    trophy.shape == TrophyShape.sovereign ||
    trophy.shape == TrophyShape.streakRadiant;

/// Menentukan apakah trofi mendapat cahaya radiant zamrud tingkat mythic atau
/// bentuk bintang/perintis.
bool _isMythicRevealTrophy(MilestoneTrophy trophy) =>
    trophy.shape == TrophyShape.star ||
    trophy.shape == TrophyShape.pioneerMedallion ||
    trophy.tier == TrophyTier.mythic;

/// Membuka satu trofi di atas latar gelap ber-blur dengan animasi mekar lencana
/// dan kartu pencapaian 9:16 yang bisa dibagikan.
Future<void> showTrophyReveal(
  BuildContext context, {
  required MilestoneTrophy trophy,
  required bool achieved,
  required String caption,
  String? description,
}) {
  return showTrophyCarousel(
    context,
    trophies: [trophy],
    achieved: achieved,
    caption: caption,
    description: description,
  );
}

/// Membuka beberapa trofi sekaligus dalam **satu** overlay.
///
/// Lencana tampil sebagai deret yang bisa digeser (PageView); lencana aktif
/// membesar, yang lain mengecil. Swipe atau ketuk untuk berpindah — kartu,
/// judul, deskripsi, dan teks bagikan mengikuti lencana aktif.
Future<void> showTrophyCarousel(
  BuildContext context, {
  required List<MilestoneTrophy> trophies,
  required bool achieved,
  required String caption,
  String? description,
}) {
  if (trophies.isEmpty) return Future<void>.value();

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: context.l10n.milestoneTitle,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => _TrophyReveal(
      trophies: trophies,
      achieved: achieved,
      caption: caption,
      description: description,
    ),
    transitionBuilder: (_, animation, _, child) {
      final curve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 8.0 * curve.value,
          sigmaY: 8.0 * curve.value,
        ),
        child: FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curve),
            child: child,
          ),
        ),
      );
    },
  );
}

class _TrophyReveal extends StatefulWidget {
  final List<MilestoneTrophy> trophies;
  final bool achieved;
  final String caption;
  final String? description;

  const _TrophyReveal({
    required this.trophies,
    required this.achieved,
    required this.caption,
    this.description,
  });

  @override
  State<_TrophyReveal> createState() => _TrophyRevealState();
}

class _TrophyRevealState extends State<_TrophyReveal>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _ambientController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  late final AnimationController _shareCardController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );
  double _frozenRotation = 0.0;
  final GlobalKey _cardBoundaryKey = GlobalKey();

  /// Mode edit latar: swipe ala PageView mengganti foto lebih dulu, lalu
  /// gradasi.
  bool _editing = false;
  bool _backdropPicked = false;
  int _backdropIndex = 0;
  double _photoOpacity = 0.7;
  double _gradientOpacity = 0.7;
  final PageController _backdropController = PageController();

  /// Indeks lencana yang sedang aktif di carousel lencana dalam kartu.
  int _index = 0;

  MilestoneTrophy get _trophy => widget.trophies[_index];

  TrophyCardBackdrop get _backdrop => trophyCardBackdrops[_backdropIndex];

  /// Batas kepekaan latar: bawah hampir transparan, atas tidak pernah
  /// mentok penuh supaya kartu tidak terlalu terang.
  static const double _minBackdropOpacity = 0.25;
  static const double _maxBackdropOpacity = 0.9;

  double get _backdropOpacity =>
      _backdrop.isPhoto ? _photoOpacity : _gradientOpacity;

  void _onEditCard() {
    setState(() {
      _editing = true;
      _backdropPicked = true;
    });
    QfMiniToast.show(
      context,
      context.l10n.milestoneSwipeBackdropHint,
      icon: LucideIcons.moveHorizontal,
    );
  }

  void _onBackdropSlider(double value) {
    final clamped = value.clamp(_minBackdropOpacity, _maxBackdropOpacity);
    setState(() {
      if (_backdrop.isPhoto) {
        _photoOpacity = clamped;
      } else {
        _gradientOpacity = clamped;
      }
    });
  }

  void _onBackdropPageChanged(int index) {
    setState(() {
      _backdropIndex = index;
      _backdropPicked = true;
    });
  }

  /// Berpindah lencana: kartu, deskripsi, dan teks bagikan mengikuti yang aktif,
  /// dan animasi mekar diulang supaya tiap lencana tetap terasa "dibuka".
  void _onTrophyChanged(int index) {
    if (index == _index) return;

    setState(() {
      _index = index;
      _editing = false;
      _backdropPicked = false;
      _backdropIndex = 0;
    });
    _frozenRotation = 0.0;
    _shareCardController.value = 0.0;
    _controller.forward(from: 0.0);
    if (widget.achieved && _hasRadiance) {
      _ambientController
        ..value = 0.0
        ..repeat();
    } else {
      _ambientController.stop();
    }
  }

  /// Lencana besar di dalam kartu. Bila ada beberapa lencana, semuanya tampil
  /// bersebelahan: yang aktif penuh (168), sisanya lebih kecil dan meredup.
  /// Mengetuk lencana lain memindahkan sorotan ke lencana itu.
  Widget _buildBadgeCarousel({
    required bool reduceMotion,
    required double ambientRotation,
    required double morph,
  }) {
    if (widget.trophies.length == 1) {
      return TrophyRevealBadge(
        trophy: _trophy,
        achieved: widget.achieved,
        progress: reduceMotion ? 1.0 : _controller.value,
        ambientRotation: ambientRotation,
      );
    }

    const activeSize = 168.0;
    const inactiveSize = 96.0;
    const step = 136.0;

    return SizedBox(
      height: activeSize,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final centerX = constraints.maxWidth / 2;

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0.0;
              if (velocity.abs() < 80.0) return;
              final next = velocity < 0 ? _index + 1 : _index - 1;
              if (next >= 0 && next < widget.trophies.length) {
                _onTrophyChanged(next);
              }
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < widget.trophies.length; i++)
                  AnimatedPositioned(
                    key: ValueKey(
                      'milestone-badge-'
                      '${widget.trophies[i].code ?? widget.trophies[i].title}',
                    ),
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    left:
                        centerX +
                        (i - _index) * step -
                        (i == _index ? activeSize : inactiveSize) / 2,
                    top:
                        (activeSize -
                            (i == _index ? activeSize : inactiveSize)) /
                        2,
                    width: i == _index ? activeSize : inactiveSize,
                    height: i == _index ? activeSize : inactiveSize,
                    child: IgnorePointer(
                      ignoring: morph > 0.01 && i != _index,
                      child: Semantics(
                        label: localizedMilestoneTitle(
                          context,
                          widget.trophies[i],
                        ),
                        button: true,
                        selected: i == _index,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _onTrophyChanged(i),
                          child: AnimatedOpacity(
                            opacity: i == _index
                                ? 1.0
                                : (morph > 0.01 ? 0.0 : 0.6),
                            duration: const Duration(milliseconds: 200),
                            child: TrophyRevealBadge(
                              trophy: widget.trophies[i],
                              achieved: widget.achieved,
                              progress: i == _index || reduceMotion
                                  ? (reduceMotion ? 1.0 : _controller.value)
                                  : 1.0,
                              ambientRotation: ambientRotation,
                              radiantOpacity: i == _index ? 1.0 : 0.0,
                              size: i == _index ? activeSize : inactiveSize,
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

  /// Kembali ke tampilan lencana awal: latar yang dipilih ikut dilepas.
  void _onBackToReveal() {
    setState(() {
      _editing = false;
      _backdropPicked = false;
      _backdropIndex = 0;
    });
    _shareCardController.reverse();
  }

  String get _description => localizedMilestoneDescription(
    context,
    _trophy,
    overrideDescription: widget.description,
  );

  String get _displayTitle => localizedMilestoneTitle(context, _trophy);

  String get _fileName {
    final slug = (_trophy.code ?? _trophy.title)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'qurafy-trofi' : 'qurafy-trofi-$slug';
  }

  /// Menyimpan gambar kartu pencapaian ke galeri foto perangkat pengguna.
  Future<void> _onSaveCard() async {
    final images = getIt<ShareCardImageService>();
    try {
      final bytes = await images.capture(_cardBoundaryKey);
      await images.saveToGallery(bytes, name: _fileName);
      if (mounted) {
        QfMiniToast.show(
          context,
          context.l10n.milestoneCardSaved,
          icon: LucideIcons.circleCheck,
          accent: true,
        );
      }
    } catch (_) {
      if (mounted) {
        QfMiniToast.show(
          context,
          context.l10n.milestoneCardSaveFailed,
          icon: LucideIcons.circleAlert,
        );
      }
    }
  }

  /// Membuka share sheet sistem untuk membagikan gambar dan teks pencapaian.
  Future<void> _onShareCard() async {
    final images = getIt<ShareCardImageService>();
    try {
      final bytes = await images.capture(_cardBoundaryKey);
      if (!mounted) return;
      final shareText =
          '$_displayTitle\n${widget.caption}\n$_description\n\n'
          '${context.l10n.shareCardFooter(kShareCardDomainLabel)}';
      await images.share(bytes, name: _fileName, text: shareText);
    } catch (_) {
      if (mounted) {
        QfMiniToast.show(
          context,
          context.l10n.milestoneCardShareFailed,
          icon: LucideIcons.circleAlert,
        );
      }
    }
  }

  /// Menyalin judul, status capaian, dan deskripsi ke clipboard sistem.
  Future<void> _onCopyText() async {
    final shareText =
        '$_displayTitle\n${widget.caption}\n$_description\n\n'
        '${context.l10n.shareCardFooter(kShareCardDomainLabel)}';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (mounted) {
      QfMiniToast.show(
        context,
        context.l10n.milestoneTextCopied,
        icon: LucideIcons.copy,
        accent: true,
      );
    }
  }

  bool get _isLegendary => _isLegendaryRevealTrophy(_trophy);

  bool get _isStar => _isMythicRevealTrophy(_trophy);

  bool get _hasRadiance => _isLegendary || _isStar;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    if (widget.achieved && _hasRadiance) {
      _ambientController.repeat();
    }
    _shareCardController.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) {
        if (mounted && widget.achieved && _hasRadiance) {
          _ambientController.forward(from: _frozenRotation).then((_) {
            if (mounted && _shareCardController.value == 0.0) {
              _ambientController.repeat();
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _ambientController.dispose();
    _shareCardController.dispose();
    _backdropController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        // Grace period: sisa ketukan dari lembar Play bisa jatuh tepat setelah
        // overlay muncul. Abaikan tap sampai animasi masuk selesai agar overlay
        // tidak tertutup seketika. Swipe tidak melewati jalur ini.
        if (_controller.isCompleted && _shareCardController.isDismissed) {
          Navigator.of(context).maybePop();
        }
      },
      child: Material(
        color: Colors.transparent,
        child: Theme(
          data: QurafyTheme.dark,
          child: Builder(
            builder: (context) {
              return SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space5,
                      vertical: QurafySpacing.space4,
                    ),
                    child: AnimatedBuilder(
                      animation: Listenable.merge([
                        _controller,
                        _ambientController,
                        _shareCardController,
                      ]),
                      builder: (context, _) {
                        final morph = Curves.easeInOutCubic.transform(
                          _shareCardController.value,
                        );

                        final viewportWidth =
                            MediaQuery.sizeOf(context).width -
                            QurafySpacing.space5 * 2;
                        final cardWidth = viewportWidth.clamp(240.0, 333.0);
                        final cardHeight = lerpDouble(386.0, 592.0, morph)!;
                        final ambientRotation = reduceMotion
                            ? 0.0
                            : (_shareCardController.isDismissed
                                  ? _ambientController.value
                                  : _frozenRotation);
                        // Gradasi terang tetap memakai tinta gelap.
                        final lightSurface =
                            _backdropPicked && _backdrop.usesDarkInk;
                        final cardPadding = lerpDouble(
                          QurafySpacing.space3,
                          QurafySpacing.space5,
                          morph,
                        )!;

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TrophyShareCardTopBar(
                              morph: morph,
                              cardWidth: cardWidth,
                              onBack: _onBackToReveal,
                              onClose: () => Navigator.of(context).maybePop(),
                            ),
                            RepaintBoundary(
                              key: _cardBoundaryKey,
                              child: SizedBox(
                                width: cardWidth,
                                height: cardHeight,
                                child: Container(
                                  clipBehavior: Clip.none,
                                  decoration: BoxDecoration(
                                    color: _backdropPicked && !lightSurface
                                        ? Colors.black
                                        : Colors.white.withValues(alpha: morph),
                                    borderRadius: BorderRadius.circular(22.0),
                                    border: _backdropPicked
                                        ? null
                                        : Border.all(
                                            color: const Color(0xFFE5E7EB)
                                                .withValues(alpha: morph),
                                            width: 1.0,
                                          ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.28 * morph,
                                        ),
                                        blurRadius: 28.0,
                                        offset: const Offset(0.0, 10.0),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    clipBehavior: Clip.none,
                                    children: [
                                      if (_backdropPicked)
                                        Positioned.fill(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              22.0,
                                            ),
                                            child: PageView.builder(
                                              controller: _backdropController,
                                              physics: _editing
                                                  ? const PageScrollPhysics()
                                                  : const NeverScrollableScrollPhysics(),
                                              onPageChanged:
                                                  _onBackdropPageChanged,
                                              itemCount:
                                                  trophyCardBackdrops.length,
                                              itemBuilder: (context, index) {
                                                final backdrop =
                                                    trophyCardBackdrops[index];
                                                return TrophyCardBackdropLayer(
                                                  backdrop: backdrop,
                                                  opacity: backdrop.isPhoto
                                                      ? _photoOpacity
                                                      : _gradientOpacity,
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: QurafySpacing.space4,
                                          vertical: cardPadding,
                                        ),
                                        child: Column(
                                          children: [
                                            TrophyShareCardHeader(
                                              morph: morph,
                                              onBackground: _backdropPicked,
                                              lightSurface: lightSurface,
                                            ),
                                            Expanded(
                                              child: Center(
                                                child: TrophyShareCardContent(
                                                  badge: _buildBadgeCarousel(
                                                    reduceMotion: reduceMotion,
                                                    ambientRotation:
                                                        ambientRotation,
                                                    morph: morph,
                                                  ),
                                                  title: _displayTitle,
                                                  caption: widget.caption,
                                                  description: _description,
                                                  morph: morph,
                                                  onBackground: _backdropPicked,
                                                  lightSurface: lightSurface,
                                                ),
                                              ),
                                            ),
                                            TrophyShareCardFooter(
                                              morph: morph,
                                              onBackground: _backdropPicked,
                                              lightSurface: lightSurface,
                                              initialActions: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    _OverlayAction(
                                                      label: context
                                                          .l10n
                                                          .commonClose,
                                                      onTap: () =>
                                                          Navigator.of(context)
                                                              .maybePop(),
                                                    ),
                                                    if (widget.achieved) ...[
                                                      Container(
                                                        width: 1.0,
                                                        height: 20.0,
                                                        color: Colors.white
                                                            .withValues(
                                                              alpha: 0.16,
                                                            ),
                                                      ),
                                                      _OverlayAction(
                                                        label: context
                                                            .l10n
                                                            .milestoneShare,
                                                        icon:
                                                            LucideIcons.share2,
                                                        emphasized: true,
                                                        onTap: () {
                                                          _frozenRotation =
                                                              _ambientController
                                                                  .value;
                                                          _ambientController
                                                              .stop();
                                                          _shareCardController
                                                              .forward();
                                                        },
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_editing && _backdropPicked)
                                        Positioned(
                                          left: 0.0,
                                          right: 0.0,
                                          top: (cardPadding / 2) + 1,
                                          child: TrophyShareCardIndicator(
                                            index: _backdropIndex,
                                            count: trophyCardBackdrops.length,
                                            lightSurface: lightSurface,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: QurafySpacing.space4),
                            AnimatedSwitcher(
                              duration: Duration(milliseconds: 500),
                              child: _editing
                                  ? TrophyShareCardEditBar(
                                      morph: morph,
                                      cardWidth: cardWidth,
                                      label: _backdrop.isPhoto
                                          ? context.l10n.milestonePhotoOpacity(
                                              _backdrop.label,
                                            )
                                          : context.l10n
                                                .milestoneGradientStrength(
                                                  _backdrop.label,
                                                ),
                                      valueLabel:
                                          '${(_backdropOpacity * 100).round()}%',
                                      value: _backdropOpacity,
                                      min: _minBackdropOpacity,
                                      max: _maxBackdropOpacity,
                                      onChanged: _onBackdropSlider,
                                      onDone: () =>
                                          setState(() => _editing = false),
                                    )
                                  : TrophyShareCardBottomActions(
                                      morph: morph,
                                      cardWidth: cardWidth,
                                      onEdit: _onEditCard,
                                      onSave: _onSaveCard,
                                      onShare: _onShareCard,
                                      onCopyText: _onCopyText,
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Lencana yang membesar, berputar satu putaran, lalu berkilau di atas cahaya radiant.
/// Animasi lencana yang dipakai dialog pencapaian dan onboarding:
/// membesar, berputar satu putaran (3D), lalu berkilau.
class TrophyRevealBadge extends StatelessWidget {
  /// Trofi yang digambar. Boleh null bila [child] diberikan langsung.
  final MilestoneTrophy? trophy;
  final bool achieved;
  final double progress;
  final double ambientRotation;
  final double radiantOpacity;
  final double size;

  /// Widget lencana pengganti bila tidak memakai [trophy] (mis. medali Pro).
  final Widget? child;

  const TrophyRevealBadge({
    super.key,
    this.trophy,
    this.child,
    required this.achieved,
    required this.progress,
    required this.ambientRotation,
    this.radiantOpacity = 1.0,
    this.size = 168.0,
  });

  @override
  Widget build(BuildContext context) {
    final spin = Curves.easeOutCubic.transform(
      (progress / 0.7).clamp(0.0, 1.0),
    );
    final scale =
        0.72 +
        0.28 * Curves.easeOutBack.transform((progress / 0.6).clamp(0.0, 1.0));
    final shine = ((progress - 0.55) / 0.45).clamp(0.0, 1.0);

    final source = trophy;
    Widget badgeWidget =
        child ??
        TrophyBadge(
          target: source!.target,
          tier: source.tier,
          achieved: achieved,
          size: size,
          shape: source.shape,
          icon: source.icon,
          customLabel: source.customLabel,
          imageAsset: source.imageAsset,
          crownCount: source.crownCount,
          juzLevel: source.juzLevel,
          activityLevel: source.activityLevel,
          streakLevel: source.streakLevel,
          ornamented: true,
        );

    if (shine > 0.0 && shine < 1.0) {
      badgeWidget = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(-1.6 + shine * 3.2, -1.0),
          end: Alignment(-0.6 + shine * 3.2, 1.0),
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.55 * (1.0 - shine)),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bounds),
        child: badgeWidget,
      );
    }

    final isLegendary = source != null && _isLegendaryRevealTrophy(source);
    final isStar = source != null && _isMythicRevealTrophy(source);
    final hasRadiance = isLegendary || isStar;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (achieved && hasRadiance && radiantOpacity > 0.01)
            Positioned(
              width: size * 2.02,
              height: size * 2.02,
              child: Opacity(
                opacity: radiantOpacity.clamp(0.0, 1.0),
                child: _RadiantBackdrop(
                  progress: progress,
                  ambientRotation: ambientRotation,
                  isCrown: isLegendary,
                ),
              ),
            ),
          Transform.scale(
            scale: scale,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(2 * math.pi * spin),
              // Lencana 52:60; FittedBox menjaga rasio tanpa memotong label.
              child: FittedBox(fit: BoxFit.contain, child: badgeWidget),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cahaya radiant yang mekar dan berputar lembut di belakang trofi.
class _RadiantBackdrop extends StatelessWidget {
  final double progress;
  final double ambientRotation;
  final bool isCrown;

  const _RadiantBackdrop({
    required this.progress,
    required this.ambientRotation,
    required this.isCrown,
  });

  @override
  Widget build(BuildContext context) {
    final burstScale =
        0.35 +
        0.65 * Curves.easeOutBack.transform((progress / 0.65).clamp(0.0, 1.0));
    final burstOpacity = ((progress - 0.05) / 0.35).clamp(0.0, 1.0);

    return Opacity(
      opacity: burstOpacity,
      child: Transform.scale(
        scale: burstScale,
        child: SizedBox(
          width: 340.0,
          height: 340.0,
          child: CustomPaint(
            painter: _RadiantBackdropPainter(
              rotation: ambientRotation * 2 * math.pi,
              isCrown: isCrown,
            ),
          ),
        ),
      ),
    );
  }
}

class _RadiantBackdropPainter extends CustomPainter {
  final double rotation;
  final bool isCrown;

  const _RadiantBackdropPainter({
    required this.rotation,
    required this.isCrown,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    final outerRadius = isCrown ? maxRadius * 0.95 : maxRadius * 0.76;
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isCrown ? const Color(0xFFF59E0B) : const Color(0xFF10B981))
                .withValues(alpha: isCrown ? 0.36 : 0.16),
            (isCrown ? const Color(0xFFB45309) : const Color(0xFF064E3B))
                .withValues(alpha: isCrown ? 0.14 : 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.60, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: outerRadius)),
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.translate(-center.dx, -center.dy);

    final rayCount = isCrown ? 16 : 8;
    final innerR = isCrown ? maxRadius * 0.22 : maxRadius * 0.28;
    final outerR = isCrown ? maxRadius * 0.92 : maxRadius * 0.70;
    final raysPath = Path();

    for (var i = 0; i < rayCount; i++) {
      final angle = i * 2 * math.pi / rayCount;
      final halfWidth = math.pi / (rayCount * (isCrown ? 2.4 : 3.4));

      final p1 = Offset(
        center.dx + innerR * math.cos(angle - halfWidth * 0.4),
        center.dy + innerR * math.sin(angle - halfWidth * 0.4),
      );
      final p2 = Offset(
        center.dx + outerR * math.cos(angle - halfWidth),
        center.dy + outerR * math.sin(angle - halfWidth),
      );
      final p3 = Offset(
        center.dx + outerR * math.cos(angle + halfWidth),
        center.dy + outerR * math.sin(angle + halfWidth),
      );
      final p4 = Offset(
        center.dx + innerR * math.cos(angle + halfWidth * 0.4),
        center.dy + innerR * math.sin(angle + halfWidth * 0.4),
      );

      raysPath
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..lineTo(p4.dx, p4.dy)
        ..close();
    }

    final rayShader = RadialGradient(
      colors: [
        (isCrown ? const Color(0xFFFFFBEB) : const Color(0xFFA7F3D0))
            .withValues(alpha: isCrown ? 0.48 : 0.20),
        (isCrown ? const Color(0xFFFDE68A) : const Color(0xFF34D399))
            .withValues(alpha: isCrown ? 0.32 : 0.08),
        Colors.transparent,
      ],
      stops: const [0.15, 0.55, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: outerR));

    canvas.drawPath(raysPath, Paint()..shader = rayShader);
    canvas.restore();

    final coreRadius = isCrown ? maxRadius * 0.55 : maxRadius * 0.40;
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: isCrown ? 0.90 : 0.45),
            (isCrown ? const Color(0xFFFDE68A) : const Color(0xFFA7F3D0))
                .withValues(alpha: isCrown ? 0.65 : 0.22),
            (isCrown ? const Color(0xFFF59E0B) : const Color(0xFF059669))
                .withValues(alpha: isCrown ? 0.28 : 0.08),
            Colors.transparent,
          ],
          stops: const [0.0, 0.35, 0.70, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: coreRadius)),
    );

    if (isCrown) {
      final scale = maxRadius / 170.0;
      _drawSparkle(
        canvas,
        Offset(center.dx - 85.0 * scale, center.dy - 65.0 * scale),
        4.5 * scale,
      );
      _drawSparkle(
        canvas,
        Offset(center.dx + 90.0 * scale, center.dy - 55.0 * scale),
        5.5 * scale,
      );
      _drawSparkle(
        canvas,
        Offset(center.dx - 75.0 * scale, center.dy + 80.0 * scale),
        3.8 * scale,
      );
      _drawSparkle(
        canvas,
        Offset(center.dx + 80.0 * scale, center.dy + 75.0 * scale),
        4.2 * scale,
      );
    }
  }

  static void _drawSparkle(Canvas canvas, Offset pos, double r) {
    canvas.drawCircle(
      pos,
      r * 1.2,
      Paint()..color = const Color(0xFFFDE68A).withValues(alpha: 0.40),
    );
    final ray = Path()
      ..moveTo(pos.dx, pos.dy - r * 1.8)
      ..lineTo(pos.dx + r * 0.3, pos.dy)
      ..lineTo(pos.dx, pos.dy + r * 1.8)
      ..lineTo(pos.dx - r * 0.3, pos.dy)
      ..close()
      ..moveTo(pos.dx - r * 1.8, pos.dy)
      ..lineTo(pos.dx, pos.dy + r * 0.3)
      ..lineTo(pos.dx + r * 1.8, pos.dy)
      ..lineTo(pos.dx, pos.dy - r * 0.3)
      ..close();
    canvas.drawPath(ray, Paint()..color = Colors.white.withValues(alpha: 0.90));
    canvas.drawCircle(pos, r * 0.35, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RadiantBackdropPainter oldDelegate) =>
      oldDelegate.rotation != rotation || oldDelegate.isCrown != isCrown;
}

class _OverlayAction extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool emphasized;

  const _OverlayAction({
    required this.label,
    required this.onTap,
    this.icon,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final color = emphasized ? colors.ink : colors.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16.0, color: color),
              const SizedBox(width: 6.0),
            ],
            Text(
              label,
              style: typography.body.copyWith(
                fontSize: 15.0,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
