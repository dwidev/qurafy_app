import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Cover kategori dari aset lokal; slug dipetakan ke
/// `assets/images/inspiration/{slug}.jpg`.
///
/// Selama foto stok belum tersedia, pemuatan gagal dan yang tampil adalah
/// gradient netral dari token — tanpa kotak atau ikon generik.
class InspirationCover extends StatelessWidget {
  final String slug;

  /// Ukuran logis tempat gambar dirender; dipakai untuk `cacheWidth` /
  /// `cacheHeight` supaya foto 1080px tidak didecode penuh.
  final double width;
  final double? height;

  /// Titik fokus saat foto 16:9 dipotong ke kartu portrait. Subjek foto owner
  /// sedikit di kiri-tengah, jadi bukan tepat center.
  final Alignment alignment;

  const InspirationCover({
    super.key,
    required this.slug,
    required this.width,
    this.height,
    this.alignment = Alignment.center,
  });

  static String assetPathFor(String slug) =>
      'assets/images/inspiration/$slug.jpg';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * dpr).round().clamp(1, 2400);
    final cacheHeight = height == null
        ? null
        : (height! * dpr).round().clamp(1, 2400);

    return Image.asset(
      assetPathFor(slug),
      fit: BoxFit.cover,
      alignment: alignment,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      errorBuilder: (context, error, stackTrace) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.edgeSoft, colors.accentFaint],
          ),
        ),
      ),
    );
  }
}
