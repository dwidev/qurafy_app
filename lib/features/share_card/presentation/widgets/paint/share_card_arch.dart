import 'package:flutter/material.dart';

/// Lengkung mihrab: kaki lurus, puncak melengkung. Dipakai ornamen mihrab,
/// garis lengkung zamrud, dan kubah latar kartu tilawah.
Path shareCardArchPath(Size size) {
  final width = size.width;
  final springY = width * 0.62;
  return Path()
    ..moveTo(0, size.height)
    ..lineTo(0, springY)
    ..quadraticBezierTo(0, 0, width / 2, 0)
    ..quadraticBezierTo(width, 0, width, springY)
    ..lineTo(width, size.height)
    ..close();
}

/// Klip bentuk lengkung mihrab.
class ShareCardArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => shareCardArchPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Garis lengkung mihrab untuk latar zamrud.
class ShareCardArchStrokePainter extends CustomPainter {
  final Color color;

  const ShareCardArchStrokePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final inset = size.width * 0.13;
    canvas.translate(inset, inset * 0.7);
    canvas.drawPath(
      shareCardArchPath(Size(size.width - inset * 2, size.height - inset)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant ShareCardArchStrokePainter oldDelegate) =>
      oldDelegate.color != color;
}
