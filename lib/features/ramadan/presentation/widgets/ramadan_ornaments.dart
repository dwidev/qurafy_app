import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design_system/ramadan_theme.dart';

/// Emblem garis minimal berbentuk ketupat geometris monoline tanpa gradasi
/// atau hiasan ekor, disiapkan hanya untuk pemakaian hemat bila diperlukan.
class KetupatMark extends StatelessWidget {
  final double size;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color? weaveColor;

  const KetupatMark({
    super.key,
    this.size = 20.0,
    this.primaryColor,
    this.secondaryColor,
    this.weaveColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _KetupatMonolinePainter(
            strokeColor: primaryColor ?? palette.ketupatDark,
            accentColor: weaveColor ?? secondaryColor ?? palette.gold,
          ),
        ),
      ),
    );
  }
}

/// Pelukis belah ketupat geometris bergaris tipis dengan dua garis anyam
/// sederhana tanpa gradien, bayangan, atau pita ekor.
class _KetupatMonolinePainter extends CustomPainter {
  final Color strokeColor;
  final Color accentColor;

  const _KetupatMonolinePainter({
    required this.strokeColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.5;
    final half = math.min(w, h) * 0.38;
    final strokeWidth = (w * 0.06).clamp(1.0, 1.5);

    final diamond = Path()
      ..moveTo(cx, cy - half)
      ..lineTo(cx + half, cy)
      ..lineTo(cx, cy + half)
      ..lineTo(cx - half, cy)
      ..close();

    final outerPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round;

    final latticePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.85).clamp(0.85, 1.25);

    canvas.drawPath(diamond, outerPaint);
    canvas.drawLine(
      Offset(cx - half * 0.5, cy - half * 0.5),
      Offset(cx + half * 0.5, cy + half * 0.5),
      latticePaint,
    );
    canvas.drawLine(
      Offset(cx + half * 0.5, cy - half * 0.5),
      Offset(cx - half * 0.5, cy + half * 0.5),
      latticePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _KetupatMonolinePainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Emblem garis minimal bulan sabit dan satu bintang kecil tanpa lingkaran
/// glow latar.
class RamadanCompactMotif extends StatelessWidget {
  final double size;
  final Color? crescentColor;
  final Color? starColor;

  const RamadanCompactMotif({
    super.key,
    this.size = 24.0,
    this.crescentColor,
    this.starColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RamadanCompactMotifPainter(
            crescent: crescentColor ?? palette.crescent,
            star: starColor ?? palette.star,
          ),
        ),
      ),
    );
  }
}

/// Pelukis emblem ringkas bulan sabit + satu bintang empat sudut tanpa glow.
class _RamadanCompactMotifPainter extends CustomPainter {
  final Color crescent;
  final Color star;

  const _RamadanCompactMotifPainter({
    required this.crescent,
    required this.star,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.43, h * 0.54);
    final outerR = w * 0.34;

    final outerCircle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: outerR));
    final cutoutCircle = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx + outerR * 0.42, center.dy - outerR * 0.24),
          radius: outerR * 0.84,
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
      Offset(w * 0.76, h * 0.28),
      w * 0.14,
      Paint()..color = star,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanCompactMotifPainter oldDelegate) {
    return oldDelegate.crescent != crescent || oldDelegate.star != star;
  }
}

/// Latar halus khusus kartu hero Ramadan Home dan kartu cerita bagikan:
/// satu lengkungan mihrab tipis bergaris emas redup dan satu pola geometris
/// 8-sudut (rub-el-hizb) beropasitas rendah tanpa lentera, bintang bertebaran,
/// atau glow.
class RamadanHeroOrnamentBackground extends StatelessWidget {
  final bool onDarkSurface;

  const RamadanHeroOrnamentBackground({super.key, this.onDarkSurface = true});

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _RamadanHeroOrnamentPainter(
              gold: onDarkSurface ? const Color(0xFFC6A15B) : palette.gold,
              onDarkSurface: onDarkSurface,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

/// Pelukis satu lengkungan mihrab hairline dan satu motif geometris 8-sudut
/// (rub-el-hizb) tipis beropasitas rendah di area kartu hero.
class _RamadanHeroOrnamentPainter extends CustomPainter {
  final Color gold;
  final bool onDarkSurface;

  const _RamadanHeroOrnamentPainter({
    required this.gold,
    required this.onDarkSurface,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final archPaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.16 : 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    final inset = 10.0;
    final archTop = inset;
    final archSpringY = math.min(size.height * 0.32, 68.0);
    final midX = size.width * 0.5;
    final leftX = inset;
    final rightX = size.width - inset;

    final mihrabPath = Path()
      ..moveTo(leftX, size.height - inset)
      ..lineTo(leftX, archSpringY)
      ..quadraticBezierTo(leftX, archTop + 14.0, midX, archTop)
      ..quadraticBezierTo(rightX, archTop + 14.0, rightX, archSpringY)
      ..lineTo(rightX, size.height - inset);
    canvas.drawPath(mihrabPath, archPaint);

    final latticePaint = Paint()
      ..color = gold.withValues(alpha: onDarkSurface ? 0.08 : 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final radius = math.min(size.width, size.height) * 0.24;
    final center = Offset(size.width - radius * 0.45, radius * 0.55);
    _drawRubElHizb(canvas, center, radius, latticePaint);
    _drawRubElHizb(canvas, center, radius * 0.58, latticePaint);
  }

  /// Menggambar satu motif rub-el-hizb (dua persegi diputar 45 derajat) halus.
  void _drawRubElHizb(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final side = radius * 1.38;
    canvas.drawRect(
      Rect.fromCenter(center: center, width: side, height: side),
      paint,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.pi / 4.0);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RamadanHeroOrnamentPainter oldDelegate) {
    return oldDelegate.gold != gold ||
        oldDelegate.onDarkSurface != onDarkSurface;
  }
}

/// Menggambar bintang empat sudut halus pada [center] berjari-jari [radius].
void _drawFourPointStar(
  Canvas canvas,
  Offset center,
  double radius,
  Paint paint,
) {
  final inner = radius * 0.30;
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
