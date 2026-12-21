import 'package:flutter/material.dart';

import 'ramadan_theme.dart';

/// Penanda [ThemeExtension] konstan yang disisipkan oleh [RamadanTheme.themeFor]
/// agar komponen inti seperti navigasi bawah dapat mengetahui tema Ramadan
/// sedang aktif tanpa mengimpor state fitur Ramadan.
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

/// Identitas visual tunggal Mode Ramadan: bulan sabit minimal dan satu bintang
/// kecil dua warna (muted antique gold + deep emerald/ivory) berukuran 10–14px.
///
/// Dipakai hemat hanya di titik fokal resmi: hero Ramadan Home, aksen tab aktif
/// bottom navigation, banner ringkas, dan tombol mengambang.
class RamadanBrandMark extends StatelessWidget {
  static const Key markKey = ValueKey('ramadan_brand_mark');

  final double size;
  final Color? crescentColor;
  final Color? starColor;

  const RamadanBrandMark({
    super.key,
    this.size = 12.0,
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
          painter: _RamadanBrandMarkPainter(
            crescentColor: crescentColor ?? palette.crescent,
            starColor: starColor ?? palette.star,
          ),
        ),
      ),
    );
  }
}

/// Pelukis vektor minimal untuk [RamadanBrandMark]: satu bulan sabit ramping
/// dan satu bintang empat sudut proporsional tanpa glow atau efek tambahan.
class _RamadanBrandMarkPainter extends CustomPainter {
  final Color crescentColor;
  final Color starColor;

  const _RamadanBrandMarkPainter({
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

    final outer = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final cutout = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx + radius * 0.42, center.dy - radius * 0.24),
          radius: radius * 0.84,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, cutout);

    canvas.drawPath(crescent, Paint()..color = crescentColor);
    _drawMinimalStar(
      canvas,
      Offset(w * 0.77, h * 0.28),
      w * 0.16,
      Paint()..color = starColor,
    );
  }

  /// Menggambar satu bintang empat sudut melengkung bersih pada [center].
  void _drawMinimalStar(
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

  @override
  bool shouldRepaint(covariant _RamadanBrandMarkPainter oldDelegate) {
    return oldDelegate.crescentColor != crescentColor ||
        oldDelegate.starColor != starColor;
  }
}
