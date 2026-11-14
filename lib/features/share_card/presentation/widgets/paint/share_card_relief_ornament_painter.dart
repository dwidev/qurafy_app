import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ornamen latar kartu "relief": deret bintang delapan susun (khatam) —
/// dua kotak sebangun yang diputar 45° — seperti ubin geometris masjid.
///
/// Tiap titik kisi digambar sebagai garis rambut. Tiap keempat bintang memakai
/// aksen hijau dan diisi wajik kecil di tengahnya; sisanya putih samar.
/// Ukurannya kecil dan jaraknya lega supaya terbaca sebagai ornamen, bukan
/// tekstur yang menutupi ayat.
class ShareCardReliefOrnamentPainter extends CustomPainter {
  final Color lineColor;
  final Color accentColor;

  const ShareCardReliefOrnamentPainter({
    required this.lineColor,
    required this.accentColor,
  });

  static const double _step = 58.0;
  static const double _radius = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final fill = Paint()..style = PaintingStyle.fill;

    var index = 0;
    for (var y = _step / 2.0; y <= size.height + _step; y += _step) {
      for (var x = _step / 2.0; x <= size.width + _step; x += _step) {
        final center = Offset(x, y);
        final isAccent = index % 4 == 0;
        final radius = _radius * (isAccent ? 1.15 : 1.0);

        stroke.color = isAccent
            ? accentColor
            : lineColor.withValues(alpha: 0.20);
        canvas.drawPath(_squarePath(center, radius, 0.0), stroke);
        canvas.drawPath(_squarePath(center, radius, math.pi / 4.0), stroke);
        if (isAccent) {
          canvas.drawPath(
            _squarePath(center, radius * 0.32, math.pi / 4.0),
            fill..color = accentColor.withValues(alpha: 0.50),
          );
        }
        index++;
      }
    }
  }

  /// Empat titik sudut yang berjarak sama dari [center]; [rotation] memutar
  /// kotak sehingga dua kotak berselisih 45° membentuk bintang delapan.
  Path _squarePath(Offset center, double radius, double rotation) {
    final path = Path();
    for (var i = 0; i < 4; i++) {
      final angle = rotation + math.pi / 2.0 * i - math.pi / 4.0;
      final point =
          center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant ShareCardReliefOrnamentPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.accentColor != accentColor;
}
