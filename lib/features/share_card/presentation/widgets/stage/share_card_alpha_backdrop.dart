import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';

/// Kotak-kotak penanda transparansi di belakang pratinjau kartu.
///
/// Hanya bahan tampilan: widget ini duduk di luar batas render kartu, jadi
/// tidak ikut terekam ke PNG hasil ekspor.
class ShareCardAlphaBackdrop extends StatelessWidget {
  const ShareCardAlphaBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CustomPaint(
      painter: _AlphaGridPainter(base: colors.surface, square: colors.edgeSoft),
    );
  }
}

class _AlphaGridPainter extends CustomPainter {
  static const double _square = 10.0;

  final Color base;
  final Color square;

  const _AlphaGridPainter({required this.base, required this.square});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    final paint = Paint()..color = square;
    for (var row = 0; row * _square < size.height; row++) {
      for (var col = row.isEven ? 0 : 1; col * _square < size.width; col += 2) {
        canvas.drawRect(
          Rect.fromLTWH(col * _square, row * _square, _square, _square),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AlphaGridPainter oldDelegate) =>
      oldDelegate.base != base || oldDelegate.square != square;
}
