import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Foto latar dengan blur opsional. Saat blur aktif gambar diperbesar sedikit
/// supaya tepinya tidak ikut memudar dan menyisakan bingkai gelap.
class ShareCardBackdropImage extends StatelessWidget {
  final String asset;
  final double blur;

  const ShareCardBackdropImage({
    super.key,
    required this.asset,
    required this.blur,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(asset, fit: BoxFit.cover);
    if (blur < 0.05) return image;

    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Transform.scale(scale: 1.15, child: image),
    );
  }
}
