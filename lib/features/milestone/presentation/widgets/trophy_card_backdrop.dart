import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/share_card/presentation/share_card_data.dart';
import 'package:qurafy_app/features/share_card/presentation/widgets/share_card_gradient.dart';

/// Satu pilihan latar kartu pencapaian: foto lebih dulu, lalu gradasi.
class TrophyCardBackdrop {
  final String label;
  final String? asset;
  final ShareCardGradient? gradient;

  const TrophyCardBackdrop({required this.label, this.asset, this.gradient});

  bool get isPhoto => asset != null;

  /// Gradasi terang butuh tinta gelap supaya teks tetap terbaca.
  bool get usesDarkInk =>
      gradient != null && !shareCardGradientUsesDarkInk(gradient!);
}

final List<TrophyCardBackdrop> trophyCardBackdrops = [
  for (final photo in ShareCardBackdrop.values)
    if (photo.asset != null)
      TrophyCardBackdrop(label: photo.label, asset: photo.asset),
  for (final gradient in ShareCardGradient.values)
    TrophyCardBackdrop(label: gradient.label, gradient: gradient),
];

/// Melukis latar kartu di belakang lencana dan teks.
class TrophyCardBackdropLayer extends StatelessWidget {
  final TrophyCardBackdrop backdrop;
  final double opacity;

  const TrophyCardBackdropLayer({
    super.key,
    required this.backdrop,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    final asset = backdrop.asset;

    if (asset != null) {
      return Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(asset, fit: BoxFit.cover),
            // Tirai gelap supaya teks putih dan lencana tetap terbaca.
            const ColoredBox(color: Color(0x40000000)),
          ],
        ),
      );
    }

    final gradientColors = shareCardGradientColors(
      backdrop.gradient!,
      context.colors,
    );

    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // Gradasi gelap tumbuh dari atas; yang terang tetap diagonal.
            begin: backdrop.usesDarkInk
                ? Alignment.topLeft
                : Alignment.topCenter,
            end: backdrop.usesDarkInk
                ? Alignment.bottomRight
                : Alignment.bottomCenter,
            colors: backdrop.usesDarkInk
                ? gradientColors
                : gradientColors.reversed.toList(),
          ),
        ),
      ),
    );
  }
}
