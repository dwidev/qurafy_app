import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../design_system/trophy_palette.dart';
import '../extensions/context_extension.dart';

/// Badge kecil "PRO" dengan gradasi hijau elektrik tegas khas Qurafy Pro.
///
/// Bawaan menggunakan gradasi hijau zamrud (#22C55E → #15803D), teks putih
/// bold, rim halus (#86EFAC), dan bayangan neon emerald yang kontras tajam.
class QfProBadge extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? textColor;
  final Gradient? gradient;
  final BoxBorder? border;
  final List<BoxShadow>? boxShadow;

  const QfProBadge({
    super.key,
    this.size = 10.0,
    this.padding,
    this.backgroundColor,
    this.textColor,
    this.gradient,
    this.border,
    this.boxShadow,
  }) : assert(
         backgroundColor == null || gradient == null,
         'Isi salah satu: backgroundColor ATAU gradient — BoxDecoration '
         'menolak keduanya sekaligus.',
       );

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;

    final defaultGradient = backgroundColor == null
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF22C55E), Color(0xFF15803D)],
          )
        : null;

    final defaultBorder =
        border ??
        Border.all(
          color: const Color(0xFF86EFAC).withValues(alpha: 0.45),
          width: 0.8,
        );

    final defaultShadow =
        boxShadow ??
        const [
          BoxShadow(
            color: Color(0x6616A34A),
            blurRadius: 6.0,
            offset: Offset(0.0, 1.5),
          ),
        ];

    return Container(
      padding:
          padding ??
          EdgeInsets.symmetric(horizontal: size * 0.7, vertical: size * 0.22),
      decoration: BoxDecoration(
        color: backgroundColor,
        gradient: gradient ?? defaultGradient,
        borderRadius: BorderRadius.circular(size * 0.55),
        border: defaultBorder,
        boxShadow: defaultShadow,
      ),
      child: Text(
        'PRO',
        style: typo.label.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: textColor ?? Colors.white,
          letterSpacing: 0.5,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Wordmark reusable "Qurafy PRO": teks "Qurafy" bersanding dengan [QfProBadge].
class QfQurafyProWordmark extends StatelessWidget {
  final double fontSize;
  final Color? textColor;
  final double badgeSize;
  final double spacing;

  const QfQurafyProWordmark({
    super.key,
    this.fontSize = 16.0,
    this.textColor,
    this.badgeSize = 9.5,
    this.spacing = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Qurafy',
          style: typo.fontVoice.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: textColor ?? colors.ink,
          ),
        ),
        SizedBox(width: spacing),
        QfProBadge(size: badgeSize),
      ],
    );
  }
}

/// Lencana medali koin emas 24K bergelombang halus (*fluted bezel*) khusus
/// anggota Qurafy Pro — dipakai baik di samping nama pengguna Pro maupun pada
/// kartu pratinjau halaman langganan.
class QfProMedalBadge extends StatelessWidget {
  final double size;

  const QfProMedalBadge({super.key, this.size = 20.0});

  @override
  Widget build(BuildContext context) {
    final detailed = size >= 34.0;
    final height = detailed ? size * (58.0 / 54.0) : size;
    final iconSize = detailed ? size * 0.325 : size * 0.44;

    return Semantics(
      label: context.l10n.coreProMedalSemantics,
      child: SizedBox(
        width: size,
        height: height,
        child: CustomPaint(
          painter: _QfProMedalPainter(detailed: detailed),
          child: Center(
            child: Icon(
              LucideIcons.crown,
              size: iconSize,
              color: const Color(0xFFFFFDF6),
              shadows: [
                Shadow(
                  color: const Color(0xFF5C2D02).withValues(alpha: 0.72),
                  offset: Offset(0.0, detailed ? 1.2 : 0.7),
                  blurRadius: detailed ? 2.2 : 1.2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pelukis koin emas 24K ber-*fluted bezel* dengan skala detail adaptif:
/// pada ukuran kecil di samping nama hanya menggambar bezel bergelombang dan
/// cincin koin agar tetap tajam; pada ukuran besar menggambar untaian daun
/// laurel timbul beserta kilau bintang.
class _QfProMedalPainter extends CustomPainter {
  final bool detailed;

  const _QfProMedalPainter({required this.detailed});

  Path _flutedBezelPath(Size size) {
    final sx = size.width / 52.0;
    final sy = size.height / (detailed ? 56.0 : 52.0);
    final cx = size.width / 2.0;
    final cy = size.height / 2.0;
    const steps = 120;

    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius = 23.2 + 1.3 * math.cos(20.0 * angle);
      final x = cx + radius * sx * math.cos(angle);
      final y = cy + radius * sy * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  void _drawSparkle(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(
      center,
      r * 0.85,
      Paint()..color = Colors.white.withValues(alpha: 0.36),
    );
    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.55)
      ..lineTo(center.dx + r * 0.26, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.55)
      ..lineTo(center.dx - r * 0.26, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.26)
      ..lineTo(center.dx + r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy - r * 0.26)
      ..close();
    canvas.drawPath(
      rayPath,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 52.0;
    final sy = size.height / (detailed ? 56.0 : 52.0);
    final rect = Offset.zero & size;
    final coinCenter = Offset(size.width / 2.0, size.height / 2.0);
    final outerBezel = _flutedBezelPath(size);

    if (detailed) {
      canvas.drawCircle(
        coinCenter,
        25.5 * sx,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  const Color(0xFFFDE68A).withValues(alpha: 0.28),
                  const Color(0xFFF59E0B).withValues(alpha: 0.10),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.62, 1.0],
              ).createShader(
                Rect.fromCircle(center: coinCenter, radius: 25.5 * sx),
              ),
      );
    }

    canvas.drawShadow(
      outerBezel,
      Colors.black.withValues(alpha: detailed ? 0.42 : 0.24),
      detailed ? 3.0 : 1.4,
      true,
    );

    canvas.drawPath(
      outerBezel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF8DC),
            Color(0xFFF7C852),
            Color(0xFFD97706),
            Color(0xFF8C4702),
          ],
          stops: [0.0, 0.30, 0.70, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(outerBezel);
    final glossRect = Rect.fromLTWH(0.0, 0.0, size.width, size.height * 0.56);
    canvas.drawRect(
      glossRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(glossRect),
    );
    canvas.restore();

    canvas.drawPath(
      outerBezel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detailed ? 1.2 : 0.75
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            TrophyPalette.legendaryRim,
            TrophyPalette.legendaryStart.withValues(alpha: 0.45),
            const Color(0xFF78350F).withValues(alpha: 0.55),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    final innerRadius = 18.6 * sx;
    final innerRect = Rect.fromCircle(center: coinCenter, radius: innerRadius);

    canvas.drawCircle(
      coinCenter,
      19.5 * sx,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detailed ? 1.1 : 0.65
        ..color = const Color(0xFF6B3404).withValues(alpha: 0.48),
    );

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

    canvas.drawCircle(
      coinCenter,
      innerRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detailed ? 1.2 : 0.75
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            TrophyPalette.legendaryRim,
            TrophyPalette.legendaryStart,
            const Color(0xFF92400E),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(innerRect),
    );

    if (!detailed) return;

    final wreathColor = const Color(0xFFFFFBEB).withValues(alpha: 0.90);
    final wreathShadow = const Color(0xFF6B3404).withValues(alpha: 0.45);
    final wreathRadius = 14.3 * sx;

    for (final side in const [-1.0, 1.0]) {
      final stem = Path();
      const stemSteps = 20;
      for (var i = 0; i <= stemSteps; i++) {
        final t = i / stemSteps;
        final a = math.pi / 2.0 + side * (0.18 + t * 2.15);
        final px = coinCenter.dx + wreathRadius * math.cos(a);
        final py = coinCenter.dy + wreathRadius * math.sin(a);
        if (i == 0) {
          stem.moveTo(px, py);
        } else {
          stem.lineTo(px, py);
        }
      }
      canvas.drawPath(
        stem.shift(Offset(0.0, 0.5 * sy)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85 * sx
          ..strokeCap = StrokeCap.round
          ..color = wreathShadow,
      );
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85 * sx
          ..strokeCap = StrokeCap.round
          ..color = wreathColor,
      );

      for (var k = 0; k < 5; k++) {
        final t = 0.14 + k * 0.18;
        final a = math.pi / 2.0 + side * (0.18 + t * 2.15);
        final bx = coinCenter.dx + wreathRadius * math.cos(a);
        final by = coinCenter.dy + wreathRadius * math.sin(a);
        final tangent = a + side * (math.pi / 2.0) - side * 0.35;
        final tx = bx + 3.1 * sx * math.cos(tangent);
        final ty = by + 3.1 * sy * math.sin(tangent);
        final cx1 = bx + 1.8 * sx * math.cos(tangent - side * 0.55);
        final cy1 = by + 1.8 * sy * math.sin(tangent - side * 0.55);
        final cx2 = bx + 1.8 * sx * math.cos(tangent + side * 0.55);
        final cy2 = by + 1.8 * sy * math.sin(tangent + side * 0.55);
        final leaf = Path()
          ..moveTo(bx, by)
          ..quadraticBezierTo(cx1, cy1, tx, ty)
          ..quadraticBezierTo(cx2, cy2, bx, by)
          ..close();
        canvas.drawPath(
          leaf.shift(Offset(0.0, 0.45 * sy)),
          Paint()..color = wreathShadow,
        );
        canvas.drawPath(leaf, Paint()..color = wreathColor);
      }
    }

    final claspSize = 1.45 * sx;
    final claspCenter = Offset(coinCenter.dx, coinCenter.dy + 14.5 * sy);
    final clasp = Path()
      ..moveTo(claspCenter.dx, claspCenter.dy - claspSize)
      ..lineTo(claspCenter.dx + claspSize, claspCenter.dy)
      ..lineTo(claspCenter.dx, claspCenter.dy + claspSize)
      ..lineTo(claspCenter.dx - claspSize, claspCenter.dy)
      ..close();
    canvas.drawPath(clasp, Paint()..color = wreathColor);

    _drawSparkle(canvas, Offset(26.0 * sx, 13.6 * sy), 2.1 * sx);
    _drawSparkle(canvas, Offset(39.8 * sx, 14.8 * sy), 2.2 * sx);
    _drawSparkle(canvas, Offset(12.2 * sx, 41.0 * sy), 1.6 * sx);
  }

  @override
  bool shouldRepaint(covariant _QfProMedalPainter oldDelegate) =>
      oldDelegate.detailed != detailed;
}
