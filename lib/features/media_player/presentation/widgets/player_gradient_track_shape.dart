import 'package:flutter/material.dart';

/// Gradasi hijau gelap khusus track pemutar: hijau segar di awal, lalu
/// berangsur ke hijau hutan. Memakai nilai hijau yang sudah dipakai grafik dan
/// bilah progres Qurafy, bukan warna baru.
const LinearGradient kPlayerTrackGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  stops: [0.0, 0.55, 1.0],
  colors: [Color(0xFF22C55E), Color(0xFF15803D), Color(0xFF065F46)],
);

/// Track slider dengan bagian aktif bergradasi.
///
/// Digambar di atas track bawaan [RoundedRectSliderTrackShape] supaya bentuk,
/// perluasan ujung, dan arah RTL tetap sama persis; yang diganti hanya isi
/// bagian aktifnya. Gradient dibuat selebar track penuh, jadi warnanya tidak
/// bergeser saat nilai berubah.
class PlayerGradientTrackShape extends RoundedRectSliderTrackShape {
  final Gradient gradient;

  const PlayerGradientTrackShape({required this.gradient});

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: additionalActiveTrackHeight,
    );

    final trackHeight = sliderTheme.trackHeight;
    if (trackHeight == null || trackHeight <= 0) return;

    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (trackRect.isEmpty) return;

    final half = trackHeight / 2;
    final isLtr = textDirection == TextDirection.ltr;
    final left = isLtr ? trackRect.left : thumbCenter.dx - half;
    final right = isLtr ? thumbCenter.dx + half : trackRect.right;
    if (right <= left) return;

    final top = trackRect.top - additionalActiveTrackHeight / 2;
    final bottom = trackRect.bottom + additionalActiveTrackHeight / 2;

    final paint = Paint()
      ..shader = gradient.createShader(
        Rect.fromLTRB(trackRect.left, top, trackRect.right, bottom),
      );

    context.canvas.drawRRect(
      RRect.fromLTRBR(
        left,
        top,
        right,
        bottom,
        Radius.circular((trackRect.height + additionalActiveTrackHeight) / 2),
      ),
      paint,
    );
  }
}
