import 'package:flutter/material.dart';

import 'ramadan_theme.dart';

/// Komposisi vektor statis tiga lentera gantung geometris, satu bulan sabit,
/// dan tiga bintang empat sudut untuk area dekoratif tajuk saat Mode Ramadan
/// aktif.
///
/// Selalu dibungkus [IgnorePointer] dan [ExcludeSemantics] tanpa animasi agar
/// tidak mengganggu interaksi, pembaca layar, maupun preferensi kurangi gerak.
class RamadanLanternCluster extends StatelessWidget {
  static const Key clusterKey = ValueKey('ramadan_lantern_cluster');

  final double width;
  final double height;
  final double opacity;
  final bool? onDarkBackdrop;

  const RamadanLanternCluster({
    super.key,
    this.width = 112.0,
    this.height = 84.0,
    this.opacity = 0.90,
    this.onDarkBackdrop,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: clusterKey,
            width: width,
            height: height,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: CustomPaint(
                painter: _RamadanLanternClusterPainter(
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                  windowFillColor: palette.emerald.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  cordColor: palette.gold.withValues(
                    alpha: isDark ? 0.58 : 0.55,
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

/// Aksen vektor ringkas (36–56px) berisi satu lentera gantung geometris,
/// bulan sabit, dan dua bintang kecil untuk tajuk banner konteks, ringkasan
/// rencana Ramadan, maupun baris pengaturan terkait.
///
/// Bersifat statis, dibungkus [IgnorePointer] dan [ExcludeSemantics] sehingga
/// aman bagi tata letak sempit, pembaca layar, dan preferensi kurangi gerak.
class RamadanLanternStarAccent extends StatelessWidget {
  static const Key accentKey = ValueKey('ramadan_lantern_star_accent');

  final double size;
  final double opacity;
  final bool? onDarkBackdrop;

  const RamadanLanternStarAccent({
    super.key,
    this.size = 40.0,
    this.opacity = 0.95,
    this.onDarkBackdrop,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: accentKey,
            width: size,
            height: size,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: CustomPaint(
                painter: _RamadanLanternStarAccentPainter(
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                  windowFillColor: palette.emerald.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  cordColor: palette.gold.withValues(
                    alpha: isDark ? 0.62 : 0.58,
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

/// Aksen sudut kanan-bawah berukuran kecil (40–52px) berisi lentera gantung,
/// bulan sabit, dan bintang empat sudut untuk menandai suasana Ramadan secara
/// konsisten pada seluruh halaman saat tema/pratinjau Ramadan aktif.
///
/// Selalu statis tanpa animasi, serta dibungkus [IgnorePointer],
/// [ExcludeSemantics], dan [RepaintBoundary] agar tidak memblokir sentuhan,
/// guliran, pembaca layar, maupun dialog dan bottom sheet.
class RamadanPageCornerOrnament extends StatelessWidget {
  static const Key ornamentKey = ValueKey('ramadan_page_corner_ornament');

  final double size;
  final double? opacity;
  final bool? onDarkBackdrop;

  const RamadanPageCornerOrnament({
    super.key,
    this.size = 46.0,
    this.opacity,
    this.onDarkBackdrop,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;
    final resolvedOpacity = (opacity ?? (isDark ? 0.62 : 0.56)).clamp(0.0, 1.0);

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: ornamentKey,
            width: size,
            height: size,
            child: Opacity(
              opacity: resolvedOpacity,
              child: CustomPaint(
                painter: _RamadanLanternStarAccentPainter(
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                  windowFillColor: palette.emerald.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  cordColor: palette.gold.withValues(
                    alpha: isDark ? 0.62 : 0.58,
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

/// Pembungkus tingkat aplikasi yang menyematkan satu [RamadanPageCornerOrnament]
/// terkurasi di pojok kanan-bawah yang aman di atas [child] tanpa pola latar
/// penuh, sehingga setiap rute mendapatkan sentuhan Ramadan yang tenang dan
/// konsisten tanpa memblokir interaksi atau navigasi bawah.
class RamadanGlobalPageOrnaments extends StatelessWidget {
  final Widget child;
  final double ornamentSize;
  final double rightOffset;
  final double bottomOffset;
  final double? opacity;

  const RamadanGlobalPageOrnaments({
    super.key,
    required this.child,
    this.ornamentSize = 46.0,
    this.rightOffset = 10.0,
    this.bottomOffset = 76.0,
    this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned(
          right: rightOffset,
          bottom: bottomPadding + bottomOffset,
          child: RamadanPageCornerOrnament(
            size: ornamentSize,
            opacity: opacity,
          ),
        ),
      ],
    );
  }
}

/// Pelukis geometris modern untuk [RamadanLanternCluster]: tiga lentera
/// gantung bertingkat, bulan sabit, dan tiga bintang empat sudut tanpa glow.
class _RamadanLanternClusterPainter extends CustomPainter {
  final Color goldColor;
  final Color emeraldColor;
  final Color windowFillColor;
  final Color cordColor;

  const _RamadanLanternClusterPainter({
    required this.goldColor,
    required this.emeraldColor,
    required this.windowFillColor,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.17, h * 0.27),
      radius: h * 0.135,
      color: goldColor,
    );

    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.28, h * 0.17),
      radius: h * 0.056,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.21, h * 0.57),
      radius: h * 0.044,
      color: goldColor.withValues(alpha: 0.85),
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.80, h * 0.22),
      radius: h * 0.048,
      color: emeraldColor.withValues(alpha: 0.90),
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.43,
      cordTopY: 0.0,
      lanternTopY: h * 0.25,
      lanternWidth: w * 0.155,
      lanternHeight: h * 0.37,
      strokeWidth: 1.15,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.67,
      cordTopY: 0.0,
      lanternTopY: h * 0.36,
      lanternWidth: w * 0.20,
      lanternHeight: h * 0.47,
      strokeWidth: 1.3,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.90,
      cordTopY: 0.0,
      lanternTopY: h * 0.14,
      lanternWidth: w * 0.125,
      lanternHeight: h * 0.30,
      strokeWidth: 1.05,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanLanternClusterPainter oldDelegate) {
    return oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor ||
        oldDelegate.windowFillColor != windowFillColor ||
        oldDelegate.cordColor != cordColor;
  }
}

/// Pelukis geometris ringkas untuk [RamadanLanternStarAccent]: satu lentera
/// gantung, bulan sabit ramping, dan dua bintang kecil.
class _RamadanLanternStarAccentPainter extends CustomPainter {
  final Color goldColor;
  final Color emeraldColor;
  final Color windowFillColor;
  final Color cordColor;

  const _RamadanLanternStarAccentPainter({
    required this.goldColor,
    required this.emeraldColor,
    required this.windowFillColor,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.27, h * 0.35),
      radius: w * 0.175,
      color: goldColor,
    );

    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.39, h * 0.18),
      radius: w * 0.075,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.24, h * 0.72),
      radius: w * 0.062,
      color: goldColor.withValues(alpha: 0.85),
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.67,
      cordTopY: 0.0,
      lanternTopY: h * 0.20,
      lanternWidth: w * 0.36,
      lanternHeight: h * 0.64,
      strokeWidth: 1.25,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanLanternStarAccentPainter oldDelegate) {
    return oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor ||
        oldDelegate.windowFillColor != windowFillColor ||
        oldDelegate.cordColor != cordColor;
  }
}

/// Menggambar satu lentera gantung geometris bergaris bersih (tali gantung,
/// cincin kecil, kubah runcing, badan berjendela zamrud lembut, rusuk vertikal,
/// alas, dan ujung bandul bawah) pada koordinat [cx].
void _drawHangingLantern({
  required Canvas canvas,
  required double cx,
  required double cordTopY,
  required double lanternTopY,
  required double lanternWidth,
  required double lanternHeight,
  required double strokeWidth,
  required Color goldColor,
  required Color emeraldColor,
  required Color windowFillColor,
  required Color cordColor,
}) {
  final halfW = lanternWidth * 0.5;
  final ringRadius = lanternWidth * 0.13;
  final ringCenterY = lanternTopY + ringRadius;
  final domeTopY = ringCenterY + ringRadius;
  final shoulderY = lanternTopY + lanternHeight * 0.26;
  final waistY = lanternTopY + lanternHeight * 0.74;
  final baseY = lanternTopY + lanternHeight * 0.86;
  final finialBottomY = lanternTopY + lanternHeight;

  final cordPaint = Paint()
    ..color = cordColor
    ..strokeWidth = strokeWidth * 0.85
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  final goldStroke = Paint()
    ..color = goldColor
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final emeraldStroke = Paint()
    ..color = emeraldColor.withValues(alpha: 0.85)
    ..strokeWidth = strokeWidth * 0.85
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final windowFill = Paint()
    ..color = windowFillColor
    ..style = PaintingStyle.fill;

  final goldFill = Paint()
    ..color = goldColor
    ..style = PaintingStyle.fill;

  canvas.drawLine(
    Offset(cx, cordTopY),
    Offset(cx, ringCenterY - ringRadius),
    cordPaint,
  );
  canvas.drawCircle(Offset(cx, ringCenterY), ringRadius, goldStroke);

  final domePath = Path()
    ..moveTo(cx - halfW * 0.76, shoulderY)
    ..quadraticBezierTo(
      cx - halfW * 0.46,
      domeTopY + (shoulderY - domeTopY) * 0.22,
      cx,
      domeTopY,
    )
    ..quadraticBezierTo(
      cx + halfW * 0.46,
      domeTopY + (shoulderY - domeTopY) * 0.22,
      cx + halfW * 0.76,
      shoulderY,
    )
    ..close();
  canvas.drawPath(domePath, windowFill);
  canvas.drawPath(domePath, goldStroke);

  final bodyPath = Path()
    ..moveTo(cx - halfW, shoulderY)
    ..lineTo(cx + halfW, shoulderY)
    ..lineTo(cx + halfW * 0.76, waistY)
    ..lineTo(cx - halfW * 0.76, waistY)
    ..close();
  canvas.drawPath(bodyPath, windowFill);
  canvas.drawPath(bodyPath, goldStroke);

  final innerArchTop = shoulderY + (waistY - shoulderY) * 0.20;
  final innerArchBottom = waistY - (waistY - shoulderY) * 0.14;
  final archHalfW = halfW * 0.34;
  final archPath = Path()
    ..moveTo(cx - archHalfW, innerArchBottom)
    ..lineTo(cx - archHalfW, innerArchTop + archHalfW * 0.7)
    ..quadraticBezierTo(
      cx,
      innerArchTop - archHalfW * 0.2,
      cx + archHalfW,
      innerArchTop + archHalfW * 0.7,
    )
    ..lineTo(cx + archHalfW, innerArchBottom);
  canvas.drawPath(archPath, emeraldStroke);

  final basePath = Path()
    ..moveTo(cx - halfW * 0.62, waistY)
    ..lineTo(cx + halfW * 0.62, waistY)
    ..lineTo(cx + halfW * 0.34, baseY)
    ..lineTo(cx - halfW * 0.34, baseY)
    ..close();
  canvas.drawPath(basePath, goldStroke);

  canvas.drawLine(
    Offset(cx, baseY),
    Offset(cx, finialBottomY - ringRadius * 0.6),
    goldStroke,
  );
  canvas.drawCircle(
    Offset(cx, finialBottomY - ringRadius * 0.55),
    ringRadius * 0.62,
    goldFill,
  );
}

/// Menggambar bulan sabit solid ramping pada [center] dengan radius [radius].
void _drawCrescent({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required Color color,
}) {
  final outer = Path()
    ..addOval(Rect.fromCircle(center: center, radius: radius));
  final cutout = Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(center.dx + radius * 0.44, center.dy - radius * 0.24),
        radius: radius * 0.84,
      ),
    );
  final crescent = Path.combine(PathOperation.difference, outer, cutout);
  canvas.drawPath(crescent, Paint()..color = color);
}

/// Menggambar satu bintang geometris empat sudut proporsional pada [center].
void _drawFourPointStar({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required Color color,
}) {
  final inner = radius * 0.28;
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
  canvas.drawPath(path, Paint()..color = color);
}
