import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/trophy_palette.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

/// Lencana trofi Qurafy — visual medali perisai untuk pencapaian tilawah.
class TrophyBadge extends StatelessWidget {
  /// Angka pencapaian, dicetak sebagai angka Arab di tengah perisai.
  final int target;

  /// Tingkat kelangkaan — menentukan warna perisai.
  final TrophyTier tier;

  /// Apakah trofi ini sudah diraih.
  final bool achieved;

  /// Lebar perisai. Tinggi mengikuti rasio 48:56.
  final double size;

  /// Bentuk khusus lencana jika ingin mengesampingkan bawaan tier.
  final TrophyShape? shape;

  /// Jika false, angka di tengah tidak digambar (misal untuk mahkota sayap samping).
  final bool showLabel;

  /// Jika true, mahkota diberi ornamen garis-garis emas filigri mewah.
  final bool ornamented;

  /// Ikon opsional untuk lencana tematik (mis. fajar, malam).
  final IconData? icon;

  /// Teks kustom opsional jika ingin berbeda dari `$target`.
  final String? customLabel;

  /// Path berkas gambar/logo opsional (misal logo Qurafy untuk perintis).
  final String? imageAsset;

  const TrophyBadge({
    super.key,
    required this.target,
    required this.tier,
    required this.achieved,
    this.size = 64.0,
    this.shape,
    this.showLabel = true,
    this.ornamented = false,
    this.icon,
    this.customLabel,
    this.imageAsset,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    const white = Colors.white;

    final resolvedShape =
        shape ??
        switch (tier) {
          TrophyTier.common => TrophyShape.shield,
          TrophyTier.rare => TrophyShape.octagon,
          TrophyTier.epic => TrophyShape.rosette,
          TrophyTier.mythic => TrophyShape.star,
          TrophyTier.legendary => TrophyShape.crown,
        };

    if (resolvedShape == TrophyShape.tripleCrown) {
      return TripleCrownBadge(
        target: target,
        tier: tier,
        achieved: achieved,
        size: size,
      );
    }

    final baseTop = !achieved
        ? colors.surface
        : switch (tier) {
            TrophyTier.common => TrophyPalette.commonStart,
            TrophyTier.rare => TrophyPalette.rareStart,
            TrophyTier.epic => TrophyPalette.epicStart,
            TrophyTier.mythic => TrophyPalette.mythicStart,
            TrophyTier.legendary => TrophyPalette.legendaryStart,
          };
    final baseBottom = !achieved
        ? colors.edgeSoft
        : switch (tier) {
            TrophyTier.common => TrophyPalette.commonEnd,
            TrophyTier.rare => TrophyPalette.rareEnd,
            TrophyTier.epic => TrophyPalette.epicEnd,
            TrophyTier.mythic => TrophyPalette.mythicEnd,
            TrophyTier.legendary => TrophyPalette.legendaryEnd,
          };
    final rimTop = resolvedShape == TrophyShape.ketupat
        ? TrophyPalette.legendaryRim
        : switch (tier) {
            TrophyTier.common => white.withValues(alpha: 0.75),
            TrophyTier.rare => white.withValues(alpha: 0.60),
            TrophyTier.epic => TrophyPalette.epicRim,
            TrophyTier.mythic => TrophyPalette.mythicRim,
            TrophyTier.legendary => TrophyPalette.legendaryRim,
          };

    /// Di atas emas, tinta gelap lebih terbaca daripada putih.
    final goldInk = achieved && resolvedShape == TrophyShape.ketupat;

    return SizedBox(
      width: size,
      height: size * 60 / 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _TrophyBadgePainter(
                shape: resolvedShape,
                tier: tier,
                achieved: achieved,
                base: _fill(baseTop, baseBottom),
                rim: _fill(
                  achieved ? rimTop : colors.muted.withValues(alpha: 0.40),
                  achieved
                      ? white.withValues(alpha: 0.04)
                      : colors.muted.withValues(alpha: 0.25),
                ),
                line: achieved ? white.withValues(alpha: 0.30) : colors.edge,
                inset: Colors.black.withValues(alpha: achieved ? 0.22 : 0.04),
                gloss: _fill(
                  white.withValues(
                    alpha: achieved
                        ? (resolvedShape == TrophyShape.ketupat ? 0.10 : 0.20)
                        : 0.30,
                  ),
                  white.withValues(alpha: 0.0),
                ),
                shade: _fill(
                  Colors.transparent,
                  Colors.black.withValues(alpha: achieved ? 0.20 : 0.05),
                ),
                shadow: Colors.black.withValues(alpha: achieved ? 0.30 : 0.10),
                ornamented: ornamented,
                showLabel: showLabel,
              ),
            ),
          ),
          if (showLabel)
            Transform.translate(
              offset: Offset(
                0.0,
                resolvedShape == TrophyShape.crown ? size * 0.08 : 0.0,
              ),
              child: SizedBox(
                width: resolvedShape == TrophyShape.crown
                    ? size * 0.42
                    : size * 0.50,
                height: resolvedShape == TrophyShape.crown
                    ? size * 0.26
                    : size * 0.40,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: imageAsset != null
                      ? Container(
                          width: size * 0.44,
                          height: size * 0.44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: achieved
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.12),
                            boxShadow: achieved
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.22,
                                      ),
                                      blurRadius: 3.5,
                                      offset: const Offset(0.0, 1.0),
                                    ),
                                  ]
                                : null,
                            border: Border.all(
                              color: achieved
                                  ? const Color(0xFFF7C852)
                                  : Colors.white.withValues(alpha: 0.18),
                              width: 1.0,
                            ),
                          ),
                          padding: EdgeInsets.all(size * 0.05),
                          child: Image.asset(
                            imageAsset!,
                            fit: BoxFit.contain,
                            color: achieved
                                ? null
                                : colors.muted.withValues(alpha: 0.45),
                            colorBlendMode: achieved ? null : BlendMode.srcIn,
                          ),
                        )
                      : icon != null
                      ? Icon(
                          icon,
                          size: size * 0.34,
                          color: goldInk
                              ? const Color(0xFF4A2A05)
                              : achieved
                              ? white
                              : colors.muted,
                          shadows: achieved && !goldInk
                              ? [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    offset: const Offset(0.0, 1.0),
                                    blurRadius: 2.0,
                                  ),
                                ]
                              : null,
                        )
                      : Text(
                          customLabel ?? '$target',
                          maxLines: 1,
                          style: typography.body.copyWith(
                            fontSize: resolvedShape == TrophyShape.crown
                                ? size * 0.30
                                : size * 0.34,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6,
                            color: goldInk
                                ? const Color(0xFF4A2A05)
                                : achieved
                                ? white
                                : colors.muted,
                            shadows: achieved && !goldInk
                                ? [
                                    Shadow(
                                      color: Colors.black.withValues(
                                        alpha:
                                            (resolvedShape ==
                                                    TrophyShape.crown ||
                                                target == 8 ||
                                                target == 10 ||
                                                target == 30 ||
                                                target == 100 ||
                                                target == 500 ||
                                                target == 1000 ||
                                                target == 2026)
                                            ? 0.55
                                            : 0.40,
                                      ),
                                      offset: const Offset(0.0, 1.0),
                                      blurRadius:
                                          (resolvedShape == TrophyShape.crown ||
                                              target == 8 ||
                                              target == 10 ||
                                              target == 30 ||
                                              target == 100 ||
                                              target == 500 ||
                                              target == 1000 ||
                                              target == 2026)
                                          ? 2.0
                                          : 1.5,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  LinearGradient _fill(Color top, Color bottom) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [top, bottom],
  );
}

typedef QfTrophyBadge = TrophyBadge;

/// Lencana trofi tiga mahkota berjajar untuk tingkat pencapaian tertinggi.
class TripleCrownBadge extends StatelessWidget {
  final int target;
  final TrophyTier tier;
  final bool achieved;
  final double size;

  const TripleCrownBadge({
    super.key,
    required this.target,
    this.tier = TrophyTier.legendary,
    this.achieved = false,
    this.size = 64.0,
  });

  @override
  Widget build(BuildContext context) {
    const sideScale = 0.70;
    const centerScale = 0.92;
    final sideOffset = size * 0.34;

    return SizedBox(
      width: size * 1.28,
      // Tinggi mengikuti rasio lencana 52:60 supaya mahkota tidak terpotong
      // dan angka tetap di tengah.
      height: size * 60 / 52,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(-sideOffset, size * 0.05),
            child: Transform.rotate(
              angle: -0.22,
              child: Transform.scale(
                scale: sideScale,
                child: TrophyBadge(
                  target: target,
                  tier: tier,
                  achieved: achieved,
                  size: size,
                  shape: TrophyShape.crown,
                  showLabel: false,
                  ornamented: true,
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(sideOffset, size * 0.05),
            child: Transform.rotate(
              angle: 0.22,
              child: Transform.scale(
                scale: sideScale,
                child: TrophyBadge(
                  target: target,
                  tier: tier,
                  achieved: achieved,
                  size: size,
                  shape: TrophyShape.crown,
                  showLabel: false,
                  ornamented: true,
                ),
              ),
            ),
          ),
          Transform.scale(
            scale: centerScale,
            child: TrophyBadge(
              target: target,
              tier: tier,
              achieved: achieved,
              size: size,
              shape: TrophyShape.crown,
              showLabel: true,
              ornamented: true,
            ),
          ),
        ],
      ),
    );
  }
}

typedef QfTripleCrownBadge = TripleCrownBadge;

class _TrophyBadgePainter extends CustomPainter {
  final TrophyShape shape;
  final TrophyTier tier;
  final bool achieved;
  final Gradient base;
  final Gradient rim;
  final Color line;
  final Color inset;
  final Gradient gloss;
  final Gradient shade;
  final Color shadow;
  final bool ornamented;
  final bool showLabel;

  const _TrophyBadgePainter({
    required this.shape,
    required this.tier,
    required this.achieved,
    required this.base,
    required this.rim,
    required this.line,
    required this.inset,
    required this.gloss,
    required this.shade,
    required this.shadow,
    this.ornamented = false,
    this.showLabel = true,
  });

  static const LinearGradient _crownGoldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFF6D8),
      Color(0xFFF7C852),
      Color(0xFFD97706),
      Color(0xFF8C4702),
    ],
    stops: [0.0, 0.30, 0.70, 1.0],
  );

  static const Rect _bounds = Rect.fromLTWH(0.0, 0.0, 52.0, 60.0);
  static const Rect _glossBounds = Rect.fromLTWH(0.0, 0.0, 52.0, 36.0);
  static const Rect _shadeBounds = Rect.fromLTWH(0.0, 24.0, 52.0, 36.0);
  static const Rect _insetBounds = Rect.fromLTWH(0.0, 5.0, 52.0, 13.0);

  Path get _outline => switch (shape) {
    TrophyShape.shield => _shield,
    TrophyShape.octagon => _octagon,
    TrophyShape.rosette => _rosette,
    TrophyShape.crown => _crown,
    TrophyShape.star => _star,
    TrophyShape.crescent => _crescent,
    TrophyShape.dome => _dome,
    TrophyShape.mihrab => _mihrab,
    TrophyShape.lantern => _lantern,
    TrophyShape.shamsa => _shamsa,
    TrophyShape.gate => _gate,
    TrophyShape.gem => _gem,
    TrophyShape.celestial => _celestial,
    TrophyShape.ketupat => _ketupat,
    TrophyShape.sovereign => _sovereign,
    TrophyShape.tripleCrown => _crown,
  };

  static final Path _shield = Path()
    ..moveTo(26.0, 3.0)
    ..cubicTo(21.0, 7.8, 12.5, 10.2, 6.0, 11.2)
    ..lineTo(6.0, 27.5)
    ..cubicTo(6.0, 41.5, 16.5, 51.0, 26.0, 57.5)
    ..cubicTo(35.5, 51.0, 46.0, 41.5, 46.0, 27.5)
    ..lineTo(46.0, 11.2)
    ..cubicTo(39.5, 10.2, 31.0, 7.8, 26.0, 3.0)
    ..close();

  static final Path _octagon = _buildOctagon();
  static final Path _star = _buildStar();
  static final Path _starEcho = _buildStarEcho();
  static final Path _crown = _buildCrown();
  static final Path _crescent = _buildCrescent();
  static final Path _dome = _buildDome();
  static final Path _mihrab = _buildMihrab();
  static final Path _lantern = _buildLantern();
  static final Path _shamsa = _buildShamsa();
  static final Path _gate = _buildGate();
  static final Path _gem = _buildGem();
  static final Path _celestial = _buildCelestial();
  static final Path _ketupat = _buildKetupat();
  static final Path _sovereign = _buildSovereign();
  static final Path _rosette = _buildRosette();

  static final Path _crownBaseBand = Path()
    ..moveTo(10.0, 45.0)
    ..cubicTo(18.0, 48.0, 34.0, 48.0, 42.0, 45.0)
    ..lineTo(42.0, 50.0)
    ..cubicTo(34.0, 53.5, 18.0, 53.5, 10.0, 50.0)
    ..close();

  static Path _buildCrown() {
    return Path()
      ..moveTo(10.0, 49.5)
      ..cubicTo(18.0, 53.5, 34.0, 53.5, 42.0, 49.5)
      ..cubicTo(43.0, 48.0, 43.0, 46.0, 42.0, 44.5)
      ..cubicTo(40.0, 36.0, 41.5, 25.0, 47.0, 18.0)
      ..arcToPoint(
        const Offset(44.0, 16.5),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(42.5, 20.0, 40.5, 23.5, 38.5, 23.5)
      ..cubicTo(37.5, 23.5, 36.5, 19.5, 37.0, 15.5)
      ..arcToPoint(
        const Offset(33.5, 14.5),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(32.5, 18.0, 31.0, 21.0, 29.0, 21.0)
      ..cubicTo(27.8, 21.0, 27.2, 16.5, 27.5, 11.5)
      ..arcToPoint(
        const Offset(24.5, 11.5),
        radius: const Radius.circular(3.2),
        clockwise: false,
      )
      ..cubicTo(24.8, 16.5, 24.2, 21.0, 23.0, 21.0)
      ..cubicTo(21.0, 21.0, 19.5, 18.0, 18.5, 14.5)
      ..arcToPoint(
        const Offset(15.0, 15.5),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(15.5, 19.5, 14.5, 23.5, 13.5, 23.5)
      ..cubicTo(11.5, 23.5, 9.5, 20.0, 8.0, 16.5)
      ..arcToPoint(
        const Offset(5.0, 18.0),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(10.5, 25.0, 12.0, 36.0, 10.0, 44.5)
      ..cubicTo(9.0, 46.0, 9.0, 48.0, 10.0, 49.5)
      ..close();
  }

  static Path _buildCrescent() {
    return Path()
      ..moveTo(26.0, 4.0)
      ..cubicTo(18.0, 7.5, 8.0, 14.0, 6.0, 28.0)
      ..cubicTo(5.0, 38.0, 12.0, 48.0, 26.0, 56.5)
      ..cubicTo(40.0, 48.0, 47.0, 38.0, 46.0, 28.0)
      ..cubicTo(44.0, 14.0, 34.0, 7.5, 26.0, 4.0)
      ..close();
  }

  static Path _buildDome() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..lineTo(27.0, 7.0)
      ..cubicTo(29.0, 12.0, 37.0, 16.0, 43.0, 23.0)
      ..cubicTo(47.5, 28.0, 47.0, 36.0, 43.0, 42.0)
      ..lineTo(43.0, 52.0)
      ..cubicTo(35.0, 56.0, 17.0, 56.0, 9.0, 52.0)
      ..lineTo(9.0, 42.0)
      ..cubicTo(5.0, 36.0, 4.5, 28.0, 9.0, 23.0)
      ..cubicTo(15.0, 16.0, 23.0, 12.0, 25.0, 7.0)
      ..lineTo(26.0, 3.0)
      ..close();
  }

  static Path _buildMihrab() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..cubicTo(20.0, 8.0, 12.0, 13.0, 8.0, 21.0)
      ..lineTo(6.0, 21.0)
      ..lineTo(6.0, 24.0)
      ..lineTo(8.0, 24.0)
      ..lineTo(8.0, 49.0)
      ..lineTo(5.0, 49.0)
      ..lineTo(5.0, 55.0)
      ..cubicTo(16.0, 57.5, 36.0, 57.5, 47.0, 55.0)
      ..lineTo(47.0, 49.0)
      ..lineTo(44.0, 49.0)
      ..lineTo(44.0, 24.0)
      ..lineTo(46.0, 24.0)
      ..lineTo(46.0, 21.0)
      ..lineTo(44.0, 21.0)
      ..cubicTo(40.0, 13.0, 32.0, 8.0, 26.0, 3.0)
      ..close();
  }

  static Path _buildLantern() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..lineTo(28.0, 6.0)
      ..lineTo(25.0, 6.0)
      ..cubicTo(29.0, 10.0, 38.0, 14.0, 43.0, 18.0)
      ..lineTo(41.0, 20.0)
      ..lineTo(47.0, 33.0)
      ..lineTo(39.0, 46.0)
      ..lineTo(42.0, 48.0)
      ..lineTo(42.0, 54.0)
      ..cubicTo(35.0, 56.5, 17.0, 56.5, 10.0, 54.0)
      ..lineTo(10.0, 48.0)
      ..lineTo(13.0, 46.0)
      ..lineTo(5.0, 33.0)
      ..lineTo(11.0, 20.0)
      ..lineTo(9.0, 18.0)
      ..cubicTo(14.0, 14.0, 23.0, 10.0, 26.0, 6.0)
      ..close();
  }

  static Path _buildShamsa() {
    final path = Path();
    const center = Offset(26.0, 30.0);
    const outerR = 25.5;
    const innerR = 19.5;
    const points = 24;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2 + i * math.pi / 12;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * 1.05 * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildGate() {
    return Path()
      ..moveTo(26.0, 4.0)
      ..cubicTo(20.0, 7.5, 16.0, 12.0, 13.0, 18.0)
      ..lineTo(13.0, 11.0)
      ..cubicTo(10.0, 7.0, 8.0, 7.0, 6.0, 11.0)
      ..lineTo(6.0, 53.0)
      ..lineTo(4.0, 55.0)
      ..lineTo(48.0, 55.0)
      ..lineTo(46.0, 53.0)
      ..lineTo(46.0, 11.0)
      ..cubicTo(44.0, 7.0, 42.0, 7.0, 39.0, 11.0)
      ..lineTo(39.0, 18.0)
      ..cubicTo(36.0, 12.0, 32.0, 7.5, 26.0, 4.0)
      ..close();
  }

  static Path _buildGem() {
    return Path()
      ..moveTo(18.0, 5.0)
      ..lineTo(34.0, 5.0)
      ..lineTo(47.0, 17.0)
      ..lineTo(47.0, 43.0)
      ..lineTo(34.0, 55.0)
      ..lineTo(18.0, 55.0)
      ..lineTo(5.0, 43.0)
      ..lineTo(5.0, 17.0)
      ..close();
  }

  static Path _buildKetupat() {
    return Path()
      ..moveTo(21.6, 11.6)
      ..cubicTo(21.8, 7.0, 24.0, 3.2, 27.0, 0.8)
      ..cubicTo(27.6, 3.8, 27.4, 8.0, 26.2, 11.6)
      ..close()
      ..moveTo(26.4, 11.6)
      ..cubicTo(28.8, 8.0, 31.2, 5.2, 34.4, 3.4)
      ..cubicTo(33.0, 6.8, 31.4, 9.8, 29.8, 12.8)
      ..close()
      ..addPath(_ketupatBody, Offset.zero)
      ..moveTo(23.4, 45.0)
      ..cubicTo(26.0, 49.0, 28.4, 53.0, 30.2, 56.8)
      ..cubicTo(30.8, 58.0, 31.4, 59.0, 32.3, 59.6)
      ..cubicTo(31.3, 59.7, 30.6, 59.3, 30.0, 58.7)
      ..cubicTo(27.6, 54.8, 24.8, 49.8, 22.2, 45.6)
      ..close();
  }

  static final Path _ketupatBody = Path()
    ..moveTo(26.0, 10.6)
    ..cubicTo(33.6, 14.6, 41.0, 20.0, 44.6, 27.6)
    ..cubicTo(41.4, 35.4, 34.2, 41.6, 27.4, 46.4)
    ..cubicTo(20.4, 41.8, 12.6, 35.4, 7.4, 28.2)
    ..cubicTo(10.4, 20.4, 18.4, 14.6, 26.0, 10.6)
    ..close();

  static Path _buildCelestial() {
    final path = Path();
    const center = Offset(26.0, 31.0);
    const outerR = 26.0;
    const innerR = 20.8;
    const points = 32;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2 + i * math.pi / 16;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildSovereign() {
    final path = Path();
    const steps = 140;
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius = 23.2 + 1.3 * math.cos(20.0 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 30.0 + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  static Path _buildRosette() {
    final path = Path();
    for (var i = 0; i <= 96; i++) {
      final angle = i * math.pi / 48;
      final radius = 22.5 + 3.0 * math.cos(8 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 30.0 + radius * 1.05 * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildOctagon() {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = math.pi / 8 + i * math.pi / 4;
      final x = 26.0 + 26.0 * math.cos(angle);
      final y = 30.0 + 26.0 * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildStar() {
    final path = Path();
    const center = Offset(26.0, 30.0);
    const outerR = 25.0;
    const innerR = 17.5;
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildStarEcho() {
    final path = Path();
    const center = Offset(26.0, 30.0);
    const outerR = 20.5;
    const innerR = 14.5;
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _scaledOutline(Path outline, double factor) => outline.transform(
    (Matrix4.identity()
          ..translateByDouble(26.0, 30.0, 0.0, 1.0)
          ..scaleByDouble(factor, factor, 1.0, 1.0)
          ..translateByDouble(-26.0, -30.0, 0.0, 1.0))
        .storage,
  );

  static Path _echoOf(Path outline) => _scaledOutline(outline, 0.84);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 52.0);

    final outline = _outline;
    final isGoldActive =
        achieved &&
        (tier == TrophyTier.legendary ||
            shape == TrophyShape.crown ||
            shape == TrophyShape.ketupat ||
            shape == TrophyShape.tripleCrown);

    if (isGoldActive) {
      canvas.drawCircle(
        const Offset(26.0, 31.0),
        27.0,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  const Color(0xFFFDE68A).withValues(alpha: 0.55),
                  const Color(0xFFF59E0B).withValues(alpha: 0.22),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ).createShader(
                Rect.fromCircle(center: const Offset(26.0, 31.0), radius: 27.0),
              ),
      );
    }

    canvas.drawShadow(outline, shadow, 2.8, true);

    final fillShader = isGoldActive
        ? _crownGoldGradient.createShader(_bounds)
        : base.createShader(_bounds);
    canvas.drawPath(outline, Paint()..shader = fillShader);

    canvas.save();
    canvas.clipPath(outline);
    canvas.drawRect(
      _glossBounds,
      Paint()..shader = gloss.createShader(_glossBounds),
    );
    canvas.drawRect(
      _shadeBounds,
      Paint()..shader = shade.createShader(_shadeBounds),
    );
    canvas.drawRect(
      _insetBounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [inset, Colors.transparent],
        ).createShader(_insetBounds),
    );

    if (isGoldActive) {
      canvas.drawRect(
        _bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.5, -1.5),
            end: Alignment(1.5, 1.5),
            colors: [
              Colors.transparent,
              Color(0x80FFFFFF),
              Color(0x18FFFFFF),
              Colors.transparent,
            ],
            stops: [0.20, 0.42, 0.54, 0.74],
          ).createShader(_bounds),
      );
    }
    canvas.restore();

    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin =
            (shape == TrophyShape.star ||
                shape == TrophyShape.shamsa ||
                shape == TrophyShape.gem ||
                shape == TrophyShape.ketupat ||
                shape == TrophyShape.celestial)
            ? StrokeJoin.miter
            : StrokeJoin.round
        ..strokeMiterLimit = 3.0
        ..shader = rim.createShader(_bounds),
    );
    if (shape != TrophyShape.crown &&
        shape != TrophyShape.tripleCrown &&
        shape != TrophyShape.star &&
        shape != TrophyShape.gem &&
        shape != TrophyShape.celestial &&
        shape != TrophyShape.sovereign &&
        shape != TrophyShape.ketupat) {
      canvas.drawPath(
        _echoOf(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = (shape == TrophyShape.shamsa)
              ? StrokeJoin.miter
              : StrokeJoin.round
          ..color = line,
      );
    }

    if (shape == TrophyShape.star) {
      canvas.drawPath(
        _starEcho,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 2.5
          ..color = line,
      );

      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..shader = rim.createShader(_bounds);
      const center = Offset(26.0, 30.0);
      for (var i = 0; i < 8; i++) {
        final angle = -math.pi / 2 + i * math.pi / 4;
        final outerX = center.dx + 25.0 * math.cos(angle);
        final outerY = center.dy + 25.0 * math.sin(angle);
        final innerX = center.dx + 20.5 * math.cos(angle);
        final innerY = center.dy + 20.5 * math.sin(angle);
        canvas.drawLine(
          Offset(innerX, innerY),
          Offset(outerX, outerY),
          rayPaint,
        );
      }
    }

    if (shape == TrophyShape.gem) {
      canvas.drawPath(
        _echoOf(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 2.5
          ..color = line,
      );
      final facetPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = line;
      canvas.drawLine(
        const Offset(5.0, 17.0),
        const Offset(12.0, 21.0),
        facetPaint,
      );
      canvas.drawLine(
        const Offset(47.0, 17.0),
        const Offset(40.0, 21.0),
        facetPaint,
      );
      canvas.drawLine(
        const Offset(47.0, 43.0),
        const Offset(40.0, 39.0),
        facetPaint,
      );
      canvas.drawLine(
        const Offset(5.0, 43.0),
        const Offset(12.0, 39.0),
        facetPaint,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(40.0, 16.0), 2.5);
      }
    }

    if (shape == TrophyShape.ketupat) {
      _paintKetupat(canvas, outline);
    }

    if (shape == TrophyShape.sovereign) {
      _paintSovereign(canvas, outline);
    }

    if (shape == TrophyShape.celestial) {
      canvas.drawPath(
        _echoOf(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 2.5
          ..color = line,
      );
      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..shader = rim.createShader(_bounds);
      const center = Offset(26.0, 31.0);
      for (var i = 0; i < 16; i++) {
        final angle = -math.pi / 2 + i * math.pi / 8;
        final outerX = center.dx + 25.5 * math.cos(angle);
        final outerY = center.dy + 25.5 * math.sin(angle);
        final innerX = center.dx + 21.0 * math.cos(angle);
        final innerY = center.dy + 21.0 * math.sin(angle);
        canvas.drawLine(
          Offset(innerX, innerY),
          Offset(outerX, outerY),
          rayPaint,
        );
      }
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 8.5), 3.2);
        _drawSparkle(canvas, const Offset(43.0, 21.0), 2.4);
        _drawSparkle(canvas, const Offset(9.0, 21.0), 2.4);
      }
    }

    if (shape == TrophyShape.shamsa) {
      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..shader = rim.createShader(_bounds);
      const center = Offset(26.0, 30.0);
      for (var i = 0; i < 12; i++) {
        final angle = -math.pi / 2 + i * math.pi / 6;
        final outerX = center.dx + 25.0 * math.cos(angle);
        final outerY = center.dy + 25.0 * 1.05 * math.sin(angle);
        final innerX = center.dx + 20.5 * math.cos(angle);
        final innerY = center.dy + 20.5 * 1.05 * math.sin(angle);
        canvas.drawLine(
          Offset(innerX, innerY),
          Offset(outerX, outerY),
          rayPaint,
        );
      }
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 7.5), 2.5);
      }
    }

    if (shape == TrophyShape.dome) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..shader = rim.createShader(_bounds);

      canvas.drawPath(
        Path()
          ..moveTo(10.0, 43.0)
          ..cubicTo(18.0, 46.0, 34.0, 46.0, 42.0, 43.0),
        arcPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(18.0, 16.0)
          ..cubicTo(20.0, 24.0, 20.0, 34.0, 18.0, 43.0),
        arcPaint..strokeWidth = 0.6,
      );
      canvas.drawPath(
        Path()
          ..moveTo(34.0, 16.0)
          ..cubicTo(32.0, 24.0, 32.0, 34.0, 34.0, 43.0),
        arcPaint..strokeWidth = 0.6,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 4.0), 3.0);
      }
    }

    if (shape == TrophyShape.lantern) {
      final lanternPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..shader = rim.createShader(_bounds);

      canvas.drawLine(
        const Offset(18.0, 20.0),
        const Offset(16.0, 46.0),
        lanternPaint,
      );
      canvas.drawLine(
        const Offset(34.0, 20.0),
        const Offset(36.0, 46.0),
        lanternPaint,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 14.0), 2.8);
      }
    }

    if (shape == TrophyShape.mihrab) {
      final mihrabPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..shader = rim.createShader(_bounds);

      canvas.drawLine(
        const Offset(10.0, 24.0),
        const Offset(10.0, 49.0),
        mihrabPaint,
      );
      canvas.drawLine(
        const Offset(42.0, 24.0),
        const Offset(42.0, 49.0),
        mihrabPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(12.0, 24.0)
          ..cubicTo(16.0, 12.0, 36.0, 12.0, 40.0, 24.0),
        mihrabPaint..strokeWidth = 0.65,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 6.0), 2.8);
      }
    }

    if (shape == TrophyShape.rosette && achieved) {
      _drawSparkle(canvas, const Offset(26.0, 7.5), 2.6);
    }

    if (shape == TrophyShape.octagon && achieved) {
      _drawSparkle(canvas, const Offset(26.0, 6.5), 2.2);
    }

    if (shape == TrophyShape.crown) {
      if (ornamented) {
        final filigreeShaderPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..strokeCap = StrokeCap.round
          ..shader = rim.createShader(_bounds);

        final filigreeHighlightPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.45
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.55);

        void drawFlutedLine(Path p) {
          canvas.drawPath(p, filigreeShaderPaint);
          canvas.drawPath(p, filigreeHighlightPaint);
        }

        drawFlutedLine(
          Path()
            ..moveTo(26.0, 13.0)
            ..lineTo(26.0, showLabel ? 26.5 : 44.0),
        );

        drawFlutedLine(
          Path()
            ..moveTo(18.5, 16.0)
            ..cubicTo(19.0, 22.0, 20.0, 27.0, 20.5, showLabel ? 27.5 : 44.0),
        );
        drawFlutedLine(
          Path()
            ..moveTo(33.5, 16.0)
            ..cubicTo(33.0, 22.0, 32.0, 27.0, 31.5, showLabel ? 27.5 : 44.0),
        );

        drawFlutedLine(
          Path()
            ..moveTo(8.0, 18.0)
            ..cubicTo(9.5, 25.0, 12.0, 35.0, 13.5, 44.0),
        );
        drawFlutedLine(
          Path()
            ..moveTo(44.0, 18.0)
            ..cubicTo(42.5, 25.0, 40.0, 35.0, 38.5, 44.0),
        );

        drawFlutedLine(
          Path()
            ..moveTo(10.0, 24.5)
            ..cubicTo(18.0, 27.5, 34.0, 27.5, 42.0, 24.5),
        );

        if (!showLabel) {
          drawFlutedLine(
            Path()
              ..moveTo(11.0, 35.0)
              ..cubicTo(18.0, 38.5, 34.0, 38.5, 41.0, 35.0),
          );
        }

        drawFlutedLine(
          Path()
            ..moveTo(10.0, 47.0)
            ..cubicTo(18.0, 50.0, 34.0, 50.0, 42.0, 47.0),
        );

        const bandHatchXs = [15.0, 20.5, 31.5, 37.0];
        for (final x in bandHatchXs) {
          drawFlutedLine(
            Path()
              ..moveTo(x, 46.5)
              ..lineTo(x, 49.5),
          );
        }
      }

      canvas.drawPath(
        _crownBaseBand,
        Paint()..shader = rim.createShader(_bounds),
      );
      canvas.drawPath(
        _crownBaseBand,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = line,
      );

      canvas.drawCircle(
        const Offset(26.0, 48.0),
        1.5,
        Paint()..color = const Color(0xFF0C1017),
      );
      canvas.drawCircle(
        const Offset(26.0, 48.0),
        1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..shader = rim.createShader(_bounds),
      );
      canvas.drawCircle(
        const Offset(25.6, 47.6),
        0.4,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );

      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 11.5), 3.2);
        _drawSparkle(canvas, const Offset(36.0, 13.5), 2.2);
        _drawSparkle(canvas, const Offset(6.5, 17.5), 1.8);
      }
    }

    canvas.restore();
  }

  /// Bayangan sisi dan anyaman ketupat: facet dari tengah badan ke tiap sudut
  /// plus pita diagonal sebagai celah anyaman.
  void _paintKetupat(Canvas canvas, Path outline) {
    const center = Offset(26.0, 28.5);
    const top = Offset(26.0, 10.6);
    const right = Offset(44.6, 27.6);
    const bottom = Offset(27.4, 46.4);
    const left = Offset(7.4, 28.2);

    void facet(Offset a, Offset b, Color color) {
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(center.dx, center.dy)
          ..close(),
        Paint()..color = color,
      );
    }

    canvas.save();
    canvas.clipPath(_ketupatBody);
    facet(top, right, Colors.white.withValues(alpha: 0.12));
    facet(right, bottom, Colors.black.withValues(alpha: 0.10));
    facet(bottom, left, Colors.black.withValues(alpha: 0.18));
    facet(left, top, Colors.white.withValues(alpha: 0.04));

    final gapPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFF4D6).withValues(alpha: 0.92);
    final seamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFF5C3604).withValues(alpha: 0.40);
    for (var i = -2; i <= 2; i++) {
      final offset = i * 11.0;
      canvas.drawLine(
        Offset(6.0 + offset, 8.0),
        Offset(46.0 + offset, 48.0),
        gapPaint,
      );
      canvas.drawLine(
        Offset(46.0 + offset, 8.0),
        Offset(6.0 + offset, 48.0),
        gapPaint,
      );
      canvas.drawLine(
        Offset(7.6 + offset, 8.0),
        Offset(47.6 + offset, 48.0),
        seamPaint,
      );
      canvas.drawLine(
        Offset(44.4 + offset, 8.0),
        Offset(4.4 + offset, 48.0),
        seamPaint,
      );
    }
    canvas.restore();

    if (achieved) {
      _drawSparkle(canvas, const Offset(22.0, 19.0), 1.8);
    }
  }

  /// Koin emas murni ber-bezel bergelombang halus (fluted bezel) dengan cincin
  /// relief bertingkat dan untaian daun laurel emas di sekeliling mahkota tengah.
  void _paintSovereign(Canvas canvas, Path outline) {
    const coinCenter = Offset(26.0, 30.0);
    const innerRadius = 18.6;
    final innerRect = Rect.fromCircle(center: coinCenter, radius: innerRadius);

    canvas.drawCircle(
      coinCenter,
      19.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = achieved
            ? const Color(0xFF6B3404).withValues(alpha: 0.48)
            : line,
    );

    if (achieved) {
      canvas.drawCircle(
        coinCenter,
        innerRadius,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.32, -0.36),
            radius: 1.15,
            colors: [
              Color(0xFFFFF9E0),
              Color(0xFFF7C852),
              Color(0xFFD97706),
              Color(0xFF92400E),
            ],
            stops: [0.0, 0.36, 0.76, 1.0],
          ).createShader(innerRect),
      );
    }

    canvas.drawCircle(
      coinCenter,
      innerRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = rim.createShader(_bounds),
    );

    final wreathColor = achieved
        ? const Color(0xFFFFFBEB).withValues(alpha: 0.88)
        : line;
    final wreathShadow = achieved
        ? const Color(0xFF6B3404).withValues(alpha: 0.42)
        : Colors.transparent;

    for (final side in const [-1.0, 1.0]) {
      final stem = Path();
      const stemSteps = 20;
      for (var i = 0; i <= stemSteps; i++) {
        final t = i / stemSteps;
        final a = math.pi / 2.0 + side * (0.18 + t * 2.15);
        final px = coinCenter.dx + 14.3 * math.cos(a);
        final py = coinCenter.dy + 14.3 * math.sin(a);
        if (i == 0) {
          stem.moveTo(px, py);
        } else {
          stem.lineTo(px, py);
        }
      }
      if (achieved) {
        canvas.drawPath(
          stem.shift(const Offset(0.0, 0.5)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85
            ..strokeCap = StrokeCap.round
            ..color = wreathShadow,
        );
      }
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..strokeCap = StrokeCap.round
          ..color = wreathColor,
      );

      for (var k = 0; k < 5; k++) {
        final t = 0.14 + k * 0.18;
        final a = math.pi / 2.0 + side * (0.18 + t * 2.15);
        final bx = coinCenter.dx + 14.3 * math.cos(a);
        final by = coinCenter.dy + 14.3 * math.sin(a);
        final tangent = a + side * (math.pi / 2.0) - side * 0.35;
        final tx = bx + 3.1 * math.cos(tangent);
        final ty = by + 3.1 * math.sin(tangent);
        final cx1 = bx + 1.8 * math.cos(tangent - side * 0.55);
        final cy1 = by + 1.8 * math.sin(tangent - side * 0.55);
        final cx2 = bx + 1.8 * math.cos(tangent + side * 0.55);
        final cy2 = by + 1.8 * math.sin(tangent + side * 0.55);
        final leaf = Path()
          ..moveTo(bx, by)
          ..quadraticBezierTo(cx1, cy1, tx, ty)
          ..quadraticBezierTo(cx2, cy2, bx, by)
          ..close();
        if (achieved) {
          canvas.drawPath(
            leaf.shift(const Offset(0.0, 0.45)),
            Paint()..color = wreathShadow,
          );
        }
        canvas.drawPath(leaf, Paint()..color = wreathColor);
      }
    }

    final clasp = Path()
      ..moveTo(26.0, 43.0)
      ..lineTo(27.5, 44.5)
      ..lineTo(26.0, 46.0)
      ..lineTo(24.5, 44.5)
      ..close();
    canvas.drawPath(clasp, Paint()..color = wreathColor);

    if (achieved) {
      _drawSparkle(canvas, const Offset(26.0, 14.6), 2.2);
      _drawSparkle(canvas, const Offset(39.8, 15.8), 2.3);
      _drawSparkle(canvas, const Offset(12.2, 42.6), 1.7);
    }
  }

  static void _drawSparkle(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(
      center,
      r * 0.9,
      Paint()..color = Colors.white.withValues(alpha: 0.40),
    );
    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.6)
      ..lineTo(center.dx + r * 0.28, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.6)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.6, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 1.6, center.dy)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close();
    canvas.drawPath(
      rayPath,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
    canvas.drawCircle(center, r * 0.35, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TrophyBadgePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.achieved != achieved ||
      oldDelegate.ornamented != ornamented ||
      oldDelegate.showLabel != showLabel ||
      oldDelegate.base != base ||
      oldDelegate.rim != rim ||
      oldDelegate.line != line ||
      oldDelegate.inset != inset ||
      oldDelegate.gloss != gloss ||
      oldDelegate.shade != shade ||
      oldDelegate.shadow != shadow;
}
