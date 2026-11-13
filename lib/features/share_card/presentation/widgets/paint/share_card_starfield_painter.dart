import 'package:flutter/material.dart';

/// Tabur bintang samar untuk gaya "malam" — posisi deterministik, bukan acak,
/// supaya kartu yang sama selalu tampil identik.
class ShareCardStarfieldPainter extends CustomPainter {
  final Color color;

  const ShareCardStarfieldPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 64; i++) {
      final dx = ((i * 73 + 17) % 100) / 100 * size.width;
      final dy = ((i * 41 + 7) % 100) / 100 * size.height;
      final alpha = 0.06 + ((i * 13) % 9) / 100;
      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(dx, dy), i % 6 == 0 ? 1.2 : 0.7, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ShareCardStarfieldPainter oldDelegate) =>
      oldDelegate.color != color;
}
