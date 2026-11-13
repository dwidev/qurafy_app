import 'package:flutter/material.dart';

import 'share_card_arch.dart';

/// Kubah berwarna (bentuk mihrab) untuk latar kartu "Ornamen".
///
/// Bentuknya meniru lengkung mihrab mushaf: kaki lurus, puncak melengkung.
/// Isi berupa gradasi sangat muda agar teks tetap terbaca, dengan garis tepi
/// dan satu garis dalam sebagai ornamen.
class ShareCardDomeBackdropPainter extends CustomPainter {
  /// Jarak dasar kubah dari tepi bawah kartu — tempat logo Qurafy menyatu.
  final double baseInset;
  final Color fillTop;
  final Color fillBottom;
  final Color borderColor;
  final Color innerLineColor;

  const ShareCardDomeBackdropPainter({
    required this.baseInset,
    required this.fillTop,
    required this.fillBottom,
    required this.borderColor,
    required this.innerLineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * 0.09;
    final width = size.width - inset * 2;
    final height = size.height - baseInset;

    final path = shareCardArchPath(Size(width, height));
    canvas.save();
    canvas.translate(inset, baseInset);

    final fill = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillTop, fillBottom],
      ).createShader(Rect.fromLTWH(0, 0, width, height));
    canvas.drawPath(path, fill);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = borderColor;
    canvas.drawPath(path, border);

    canvas.translate(8.0, 0.0);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = innerLineColor;
    canvas.drawPath(
      shareCardArchPath(Size(width - 16.0, height - 8.0)),
      innerPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ShareCardDomeBackdropPainter oldDelegate) =>
      oldDelegate.baseInset != baseInset ||
      oldDelegate.fillTop != fillTop ||
      oldDelegate.fillBottom != fillBottom ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.innerLineColor != innerLineColor;
}
