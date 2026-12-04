import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Cover kategori dari aset lokal; slug dipetakan ke
/// `assets/images/inspiration/{slug}.jpg`.
///
/// Selama foto stok belum tersedia, pemuatan gagal dan yang tampil adalah
/// gradient netral dari token — tanpa kotak atau ikon generik.
class InspirationCover extends StatelessWidget {
  final String slug;

  /// Lebar logis tempat gambar dirender; dipakai untuk `cacheWidth` supaya
  /// foto 1280px tidak didecode penuh.
  ///
  /// Sengaja hanya lebar: memberi `cacheWidth` dan `cacheHeight` sekaligus
  /// membuat Flutter men-decode ke rasio itu (foto terlihat tertarik), lalu
  /// `BoxFit.cover` memotongnya dengan benar.
  final double width;

  /// Titik fokus saat foto 16:9 dipotong ke kartu portrait. Subjek foto owner
  /// sedikit di kiri-tengah, jadi bukan tepat center.
  final Alignment alignment;

  /// Jalur aset khusus (mis. banner halaman); bila kosong memakai [slug].
  final String? assetPath;

  /// Warna yang di-blend ke foto (mis. hitam transparan agar teks di atasnya
  /// terbaca). `null` = foto apa adanya.
  final Color? tint;

  const InspirationCover({
    super.key,
    required this.slug,
    required this.width,
    this.alignment = Alignment.center,
    this.assetPath,
    this.tint,
  });

  /// Banner besar halaman katalog — satu aset, bukan cover kategori.
  static const String bannerAsset = 'assets/images/inspiration/inspiration.jpg';

  static String assetPathFor(String slug) =>
      'assets/images/inspiration/$slug.jpg';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * dpr).round().clamp(1, 2400);

    return Image.asset(
      assetPath ?? assetPathFor(slug),
      fit: BoxFit.cover,
      alignment: alignment,
      cacheWidth: cacheWidth,
      color: tint,
      colorBlendMode: tint == null ? null : BlendMode.darken,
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
