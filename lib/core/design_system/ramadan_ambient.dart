import 'package:flutter/material.dart';

import 'ramadan_theme.dart';

/// Penanda [ThemeExtension] konstan yang disisipkan oleh [RamadanTheme.themeFor]
/// agar komponen inti seperti [QfSectionLabel] atau navigasi bawah dapat
/// mengetahui tema Ramadan sedang aktif tanpa mengimpor state fitur Ramadan.
class RamadanThemeMarker extends ThemeExtension<RamadanThemeMarker> {
  final bool isActive;

  const RamadanThemeMarker({this.isActive = true});

  static const RamadanThemeMarker active = RamadanThemeMarker();

  /// Mengembalikan `true` apabila [ThemeData] pada [context] menyertakan
  /// penanda tema Ramadan yang aktif.
  static bool isActiveIn(BuildContext context) {
    return isActiveTheme(Theme.of(context));
  }

  /// Mengembalikan `true` apabila [theme] menyertakan penanda tema Ramadan
  /// yang aktif.
  static bool isActiveTheme(ThemeData theme) {
    return theme.extension<RamadanThemeMarker>()?.isActive ?? false;
  }

  @override
  RamadanThemeMarker copyWith({bool? isActive}) {
    return RamadanThemeMarker(isActive: isActive ?? this.isActive);
  }

  @override
  RamadanThemeMarker lerp(ThemeExtension<RamadanThemeMarker>? other, double t) {
    if (other is! RamadanThemeMarker) return this;
    return t < 0.5 ? this : other;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is RamadanThemeMarker && other.isActive == isActive);
  }

  @override
  int get hashCode => isActive.hashCode;
}

/// Pembungkus ornamen Ramadan global beropasitas rendah yang melapisi [child]
/// dengan motif vektor bulan sabit, bintang, lentera mini, dan ketupat halus
/// di sudut/tepi layar.
///
/// Lapisan ornamen dibungkus [IgnorePointer], [ExcludeSemantics], dan
/// [RepaintBoundary] serta bersifat statis (tanpa animasi atau aset) sehingga
/// tidak menghalangi ketukan/guliran, aman bagi screen reader, hemat memori,
/// dan otomatis menghormati preferensi kurangi gerak.
class RamadanAmbientOverlay extends StatelessWidget {
  static const Key overlayKey = ValueKey('ramadan_ambient_overlay');

  final Widget child;

  const RamadanAmbientOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = RamadanOrnamentPalette.of(context);
    final padding = MediaQuery.paddingOf(context);

    return Stack(
      alignment: Alignment.topLeft,
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                key: overlayKey,
                child: CustomPaint(
                  painter: _RamadanAmbientPainter(
                    crescentColor: palette.crescent,
                    starColor: palette.star,
                    goldColor: palette.gold,
                    ketupatColor: isDark
                        ? palette.ketupatLight
                        : palette.ketupatDark,
                    isDark: isDark,
                    topInset: padding.top,
                    bottomInset: padding.bottom,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pelukis vektor statis untuk aksen sudut/tepi [RamadanAmbientOverlay] yang
/// menggunakan kurang dari 20 elemen ringan dengan opasitas rendah agar
/// keterbacaan teks tetap terjaga di mode terang maupun gelap.
class _RamadanAmbientPainter extends CustomPainter {
  final Color crescentColor;
  final Color starColor;
  final Color goldColor;
  final Color ketupatColor;
  final bool isDark;
  final double topInset;
  final double bottomInset;

  const _RamadanAmbientPainter({
    required this.crescentColor,
    required this.starColor,
    required this.goldColor,
    required this.ketupatColor,
    required this.isDark,
    required this.topInset,
    required this.bottomInset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || size.width < 48.0 || size.height < 48.0) return;

    final primaryAlpha = isDark ? 0.16 : 0.11;
    final secondaryAlpha = isDark ? 0.14 : 0.09;
    final lineAlpha = isDark ? 0.11 : 0.07;

    final topBase = topInset + 10.0;
    final bottomBase = size.height - bottomInset - 72.0;

    final archPaint = Paint()
      ..color = goldColor.withValues(alpha: lineAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final topRightArch = Path()
      ..moveTo(size.width - 84.0, topInset)
      ..quadraticBezierTo(
        size.width - 68.0,
        topBase + 56.0,
        size.width,
        topBase + 76.0,
      );
    canvas.drawPath(topRightArch, archPaint);

    final moonCenter = Offset(size.width - 34.0, topBase + 22.0);
    canvas.drawPath(
      _buildCrescentPath(moonCenter, 13.5),
      Paint()..color = crescentColor.withValues(alpha: primaryAlpha),
    );

    final starPaint = Paint()
      ..color = starColor.withValues(alpha: primaryAlpha);
    _drawFourPointStar(
      canvas,
      Offset(size.width - 15.0, topBase + 10.0),
      4.4,
      starPaint,
    );
    _drawFourPointStar(
      canvas,
      Offset(size.width - 54.0, topBase + 13.0),
      3.0,
      Paint()..color = starColor.withValues(alpha: secondaryAlpha),
    );

    _drawMinimalLantern(
      canvas,
      Offset(size.width - 15.0, topBase + 34.0),
      goldColor.withValues(alpha: secondaryAlpha),
      starColor.withValues(alpha: primaryAlpha),
    );

    _drawFourPointStar(
      canvas,
      Offset(20.0, topBase + 16.0),
      3.2,
      Paint()..color = starColor.withValues(alpha: lineAlpha + 0.02),
    );
    canvas.drawCircle(
      Offset(34.0, topBase + 10.0),
      1.4,
      Paint()..color = goldColor.withValues(alpha: lineAlpha + 0.02),
    );

    if (bottomBase > topBase + 120.0) {
      final bottomLeftArch = Path()
        ..moveTo(0.0, bottomBase - 26.0)
        ..quadraticBezierTo(44.0, bottomBase - 18.0, 62.0, bottomBase + 34.0);
      canvas.drawPath(bottomLeftArch, archPaint);

      _drawMinimalKetupat(
        canvas,
        Offset(24.0, bottomBase + 6.0),
        15.0,
        ketupatColor.withValues(alpha: secondaryAlpha),
      );

      _drawFourPointStar(
        canvas,
        Offset(44.0, bottomBase - 12.0),
        3.0,
        Paint()..color = starColor.withValues(alpha: secondaryAlpha),
      );
      _drawFourPointStar(
        canvas,
        Offset(size.width - 20.0, bottomBase + 2.0),
        3.2,
        Paint()..color = starColor.withValues(alpha: lineAlpha + 0.02),
      );
    }
  }

  /// Menggambar siluet lentera gantung minimalis dari tiga elemen ringan:
  /// tali gantung, rangka belah ketupat lembut, dan titik cahaya inti.
  void _drawMinimalLantern(
    Canvas canvas,
    Offset anchorTop,
    Color strokeColor,
    Color coreColor,
  ) {
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeJoin = StrokeJoin.round;

    final bodyTop = anchorTop.dy + 9.0;
    final bodyMid = bodyTop + 7.5;
    final bodyBottom = bodyTop + 15.0;

    canvas.drawLine(anchorTop, Offset(anchorTop.dx, bodyTop), strokePaint);

    final bodyPath = Path()
      ..moveTo(anchorTop.dx, bodyTop)
      ..lineTo(anchorTop.dx + 5.5, bodyMid)
      ..lineTo(anchorTop.dx, bodyBottom)
      ..lineTo(anchorTop.dx - 5.5, bodyMid)
      ..close();
    canvas.drawPath(bodyPath, strokePaint);

    canvas.drawCircle(
      Offset(anchorTop.dx, bodyMid),
      1.8,
      Paint()..color = coreColor,
    );
  }

  /// Menggambar aksen ketupat geometris tipis dengan dua garis anyaman silang
  /// sederhana di sudut kiri bawah.
  void _drawMinimalKetupat(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
  ) {
    final half = size * 0.5;
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeJoin = StrokeJoin.round;

    final diamond = Path()
      ..moveTo(center.dx, center.dy - half)
      ..lineTo(center.dx + half * 0.85, center.dy)
      ..lineTo(center.dx, center.dy + half)
      ..lineTo(center.dx - half * 0.85, center.dy)
      ..close();
    canvas.drawPath(diamond, strokePaint);

    canvas.drawLine(
      Offset(center.dx - half * 0.42, center.dy - half * 0.5),
      Offset(center.dx + half * 0.42, center.dy + half * 0.5),
      strokePaint,
    );
    canvas.drawLine(
      Offset(center.dx + half * 0.42, center.dy - half * 0.5),
      Offset(center.dx - half * 0.42, center.dy + half * 0.5),
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanAmbientPainter oldDelegate) {
    return oldDelegate.crescentColor != crescentColor ||
        oldDelegate.starColor != starColor ||
        oldDelegate.goldColor != goldColor ||
        oldDelegate.ketupatColor != ketupatColor ||
        oldDelegate.isDark != isDark ||
        oldDelegate.topInset != topInset ||
        oldDelegate.bottomInset != bottomInset;
  }
}

/// Ikon vektor kecil bulan sabit + bintang empat sudut (bawaan 13px) untuk
/// aksen judul seksi dan indikator aktif saat tema Ramadan menyala.
class RamadanCrescentStarMark extends StatelessWidget {
  static const Key markKey = ValueKey('ramadan_crescent_star_mark');

  final double size;
  final Color? crescentColor;
  final Color? starColor;

  const RamadanCrescentStarMark({
    super.key,
    this.size = 13.0,
    this.crescentColor,
    this.starColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        key: markKey,
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RamadanCrescentStarPainter(
            crescentColor: crescentColor ?? palette.crescent,
            starColor: starColor ?? palette.star,
          ),
        ),
      ),
    );
  }
}

/// Pelukis vektor ringan untuk [RamadanCrescentStarMark].
class _RamadanCrescentStarPainter extends CustomPainter {
  final Color crescentColor;
  final Color starColor;

  const _RamadanCrescentStarPainter({
    required this.crescentColor,
    required this.starColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.42, h * 0.54);
    final radius = w * 0.36;

    canvas.drawPath(
      _buildCrescentPath(center, radius),
      Paint()..color = crescentColor,
    );
    _drawFourPointStar(
      canvas,
      Offset(w * 0.77, h * 0.28),
      w * 0.17,
      Paint()..color = starColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanCrescentStarPainter oldDelegate) {
    return oldDelegate.crescentColor != crescentColor ||
        oldDelegate.starColor != starColor;
  }
}

/// Membentuk lintasan bulan sabit dengan mengurangi lingkaran dalam dari
/// lingkaran luar berpusat di [center] berjari-jari [radius].
Path _buildCrescentPath(Offset center, double radius) {
  final outer = Path()
    ..addOval(Rect.fromCircle(center: center, radius: radius));
  final cutout = Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(center.dx + radius * 0.44, center.dy - radius * 0.24),
        radius: radius * 0.84,
      ),
    );
  return Path.combine(PathOperation.difference, outer, cutout);
}

/// Menggambar bintang empat sudut melengkung halus di [center] berjari-jari
/// [radius].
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
