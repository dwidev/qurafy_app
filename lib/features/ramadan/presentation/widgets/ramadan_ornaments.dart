import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design_system/ramadan_theme.dart';

/// Ikon vektor ketupat anyaman lucu dan hangat untuk penanda hari selesai,
/// streak, dan aksen visual Mode Ramadan 1448 H.
class KetupatMark extends StatelessWidget {
  final double size;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color? weaveColor;

  const KetupatMark({
    super.key,
    this.size = 24.0,
    this.primaryColor,
    this.secondaryColor,
    this.weaveColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KetupatPainter(
          primary: primaryColor ?? palette.ketupatLight,
          secondary: secondaryColor ?? palette.ketupatDark,
          weave: weaveColor ?? palette.goldSoft,
        ),
      ),
    );
  }
}

/// Pelukis ketupat belah ketupat dengan anyaman lembut dan pita ekor kecil.
class _KetupatPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final Color weave;

  const _KetupatPainter({
    required this.primary,
    required this.secondary,
    required this.weave,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final topY = h * 0.12;
    final midY = h * 0.48;
    final bottomY = h * 0.84;
    final halfW = w * 0.36;

    final stemPaint = Paint()
      ..color = secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.065).clamp(1.2, 2.4)
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(cx, h * 0.02), Offset(cx, topY), stemPaint);

    final tailPathLeft = Path()
      ..moveTo(cx - w * 0.04, bottomY - h * 0.02)
      ..quadraticBezierTo(cx - w * 0.14, h * 0.94, cx - w * 0.22, h * 0.97);
    final tailPathRight = Path()
      ..moveTo(cx + w * 0.04, bottomY - h * 0.02)
      ..quadraticBezierTo(cx + w * 0.14, h * 0.94, cx + w * 0.22, h * 0.97);
    canvas.drawPath(tailPathLeft, stemPaint);
    canvas.drawPath(tailPathRight, stemPaint);

    final bodyPath = Path()
      ..moveTo(cx, topY)
      ..lineTo(cx + halfW, midY)
      ..lineTo(cx, bottomY)
      ..lineTo(cx - halfW, midY)
      ..close();

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [primary, secondary],
      ).createShader(Offset.zero & size);
    canvas.drawPath(bodyPath, bodyPaint);

    canvas.save();
    canvas.clipPath(bodyPath);
    final weavePaint = Paint()
      ..color = weave.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.055).clamp(0.9, 1.8);

    for (final offset in [-0.16, 0.0, 0.16]) {
      canvas.drawLine(
        Offset(cx - halfW + w * offset, topY),
        Offset(cx + halfW + w * offset, bottomY),
        weavePaint,
      );
      canvas.drawLine(
        Offset(cx + halfW + w * offset, topY),
        Offset(cx - halfW + w * offset, bottomY),
        weavePaint,
      );
    }
    canvas.restore();

    final outlinePaint = Paint()
      ..color = secondary.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.045).clamp(0.8, 1.5);
    canvas.drawPath(bodyPath, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _KetupatPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.weave != weave;
  }
}

/// Lencana vektor ringkas bergambar bulan sabit hangat, bintang kecil, dan
/// siluet lentera untuk banner Beranda maupun kepala kartu Ramadan.
class RamadanCompactMotif extends StatelessWidget {
  final double size;
  final Color? crescentColor;
  final Color? starColor;

  const RamadanCompactMotif({
    super.key,
    this.size = 36.0,
    this.crescentColor,
    this.starColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RamadanCompactMotifPainter(
          crescent: crescentColor ?? palette.crescent,
          star: starColor ?? palette.star,
          glow: palette.goldSoft,
        ),
      ),
    );
  }
}

/// Pelukis lencana bulan sabit dan bintang sudut empat yang bersih dan lucu.
class _RamadanCompactMotifPainter extends CustomPainter {
  final Color crescent;
  final Color star;
  final Color glow;

  const _RamadanCompactMotifPainter({
    required this.crescent,
    required this.star,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.44, h * 0.54);
    final outerR = w * 0.31;

    final glowPaint = Paint()..color = glow.withValues(alpha: 0.7);
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.46, glowPaint);

    final outerCircle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: outerR));
    final cutoutCircle = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx + outerR * 0.42, center.dy - outerR * 0.24),
          radius: outerR * 0.86,
        ),
      );
    final moonPath = Path.combine(
      PathOperation.difference,
      outerCircle,
      cutoutCircle,
    );
    canvas.drawPath(moonPath, Paint()..color = crescent);

    _drawFourPointStar(
      canvas,
      Offset(w * 0.72, h * 0.30),
      w * 0.12,
      Paint()..color = star,
    );
    _drawFourPointStar(
      canvas,
      Offset(w * 0.78, h * 0.56),
      w * 0.07,
      Paint()..color = star.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanCompactMotifPainter oldDelegate) {
    return oldDelegate.crescent != crescent ||
        oldDelegate.star != star ||
        oldDelegate.glow != glow;
  }
}

/// Latar ornamen geometris halus dengan bulan sabit, lentera gantung, dan
/// bintang berkilau untuk kartu hero Ramadan dan kartu pratinjau bagikan.
class RamadanHeroOrnamentBackground extends StatelessWidget {
  final bool onDarkSurface;

  const RamadanHeroOrnamentBackground({super.key, this.onDarkSurface = true});

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RamadanHeroOrnamentPainter(
            gold: onDarkSurface ? const Color(0xFFF6C453) : palette.gold,
            emerald: onDarkSurface
                ? const Color(0xFF34D399)
                : palette.ketupatLight,
            onDarkSurface: onDarkSurface,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Pelukis ornamen geometris halus 8-sudut, lentera gantung, bulan sabit, dan
/// bintang di sudut kanan atas tanpa mengganggu keterbacaan teks utama.
class _RamadanHeroOrnamentPainter extends CustomPainter {
  final Color gold;
  final Color emerald;
  final bool onDarkSurface;

  const _RamadanHeroOrnamentPainter({
    required this.gold,
    required this.emerald,
    required this.onDarkSurface,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final latticeAlpha = onDarkSurface ? 0.08 : 0.09;
    final latticePaint = Paint()
      ..color = gold.withValues(alpha: latticeAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    _drawEightPointStar(
      canvas,
      Offset(size.width * 0.88, size.height * 0.78),
      math.min(size.width, size.height) * 0.24,
      latticePaint,
    );
    _drawEightPointStar(
      canvas,
      Offset(size.width * 0.10, size.height * 0.86),
      math.min(size.width, size.height) * 0.14,
      Paint()
        ..color = emerald.withValues(alpha: latticeAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final lanternX = size.width - 34.0;
    final cordPaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.45 : 0.35)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(lanternX, 0.0), Offset(lanternX, 20.0), cordPaint);
    _drawMiniLantern(canvas, Offset(lanternX, 20.0), 18.0);

    final secondLanternX = size.width - 66.0;
    canvas.drawLine(
      Offset(secondLanternX, 0.0),
      Offset(secondLanternX, 11.0),
      cordPaint,
    );
    _drawMiniLantern(canvas, Offset(secondLanternX, 11.0), 12.5);

    final crescentCenter = Offset(size.width - 96.0, 26.0);
    final outerCircle = Path()
      ..addOval(Rect.fromCircle(center: crescentCenter, radius: 11.0));
    final innerCircle = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(crescentCenter.dx + 4.8, crescentCenter.dy - 2.6),
          radius: 9.4,
        ),
      );
    final moon = Path.combine(
      PathOperation.difference,
      outerCircle,
      innerCircle,
    );
    canvas.drawPath(
      moon,
      Paint()..color = gold.withValues(alpha: onDarkSurface ? 0.65 : 0.45),
    );

    final starPaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.60 : 0.42);
    _drawFourPointStar(canvas, Offset(size.width - 84.0, 44.0), 4.5, starPaint);
    _drawFourPointStar(canvas, Offset(size.width - 52.0, 48.0), 3.2, starPaint);
    _drawFourPointStar(
      canvas,
      Offset(size.width - 118.0, 18.0),
      3.0,
      starPaint,
    );
  }

  /// Menggambar satu lentera bulat bergaya lembut lengkap dengan cahaya hangat.
  void _drawMiniLantern(Canvas canvas, Offset topCenter, double height) {
    final capWidth = height * 0.56;
    final bodyWidth = height * 0.72;
    final bodyTop = topCenter.dy + height * 0.18;
    final bodyBottom = topCenter.dy + height * 0.88;

    final glowPaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.22 : 0.16);
    canvas.drawCircle(
      Offset(topCenter.dx, (bodyTop + bodyBottom) * 0.5),
      height * 0.68,
      glowPaint,
    );

    final capPath = Path()
      ..moveTo(topCenter.dx, topCenter.dy)
      ..lineTo(topCenter.dx + capWidth * 0.5, bodyTop)
      ..lineTo(topCenter.dx - capWidth * 0.5, bodyTop)
      ..close();

    final strokePaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.72 : 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final fillPaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.24 : 0.18);

    canvas.drawPath(capPath, fillPaint);
    canvas.drawPath(capPath, strokePaint);

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        topCenter.dx - bodyWidth * 0.5,
        bodyTop,
        topCenter.dx + bodyWidth * 0.5,
        bodyBottom,
      ),
      Radius.circular(bodyWidth * 0.36),
    );
    canvas.drawRRect(bodyRect, fillPaint);
    canvas.drawRRect(bodyRect, strokePaint);

    canvas.drawCircle(
      Offset(topCenter.dx, (bodyTop + bodyBottom) * 0.52),
      height * 0.14,
      Paint()..color = gold.withValues(alpha: onDarkSurface ? 0.88 : 0.68),
    );

    canvas.drawLine(
      Offset(topCenter.dx, bodyBottom),
      Offset(topCenter.dx, topCenter.dy + height),
      strokePaint,
    );
  }

  /// Menggambar motif geometris rub-el-hizb (dua persegi diputar 45 derajat).
  void _drawEightPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final rect = Rect.fromCenter(
      center: center,
      width: radius * 1.4,
      height: radius * 1.4,
    );
    canvas.drawRect(rect, paint);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.pi / 4.0);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: radius * 1.4,
        height: radius * 1.4,
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RamadanHeroOrnamentPainter oldDelegate) {
    return oldDelegate.gold != gold ||
        oldDelegate.emerald != emerald ||
        oldDelegate.onDarkSurface != onDarkSurface;
  }
}

/// Menggambar bintang berkilau empat sudut pada [center] dengan radius [radius].
void _drawFourPointStar(
  Canvas canvas,
  Offset center,
  double radius,
  Paint paint,
) {
  final inner = radius * 0.32;
  final path = Path()
    ..moveTo(center.dx, center.dy - radius)
    ..quadraticBezierTo(
      center.dx + inner,
      center.dy - inner,
      center.dx + radius,
      center.dy,
    )
    ..quadraticBezierTo(
      center.dx + inner,
      center.dy + inner,
      center.dx,
      center.dy + radius,
    )
    ..quadraticBezierTo(
      center.dx - inner,
      center.dy + inner,
      center.dx - radius,
      center.dy,
    )
    ..quadraticBezierTo(
      center.dx - inner,
      center.dy - inner,
      center.dx,
      center.dy - radius,
    )
    ..close();
  canvas.drawPath(path, paint);
}
