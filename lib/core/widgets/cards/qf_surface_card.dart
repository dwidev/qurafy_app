import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Kartu permukaan putih standar Qurafy — dasar dari semua kartu di aplikasi.
///
/// Satu-satunya tempat pola "kartu putih" didefinisikan: `surface` dengan
/// sudut membulat 20, border `edgeSoft` tipis, dan bayangan lembut. Kartu lain
/// (Pengaturan, Pemberitahuan, dashboard Home, Analitik, dsb.) seharusnya
/// memakai widget ini supaya tidak lagi menyalin `BoxDecoration` yang sama di
/// banyak file.
///
/// Beberapa kartu butuh pengecualian kecil (mis. kartu gradasi gelap, kartu
/// tanpa bayangan). Karena itu [gradient], [border], dan [shadow] bisa di-`null`-
/// kan bila perlu — tapi bawaan tetap pola seragam.
class QfSurfaceCard extends StatelessWidget {
  final Widget child;

  /// Padding di dalam kartu. Default `null` — biarkan konten yang mengatur
  /// napasnya sendiri (kartu dengan baris terbagi memakai padding per-baris).
  final EdgeInsetsGeometry? padding;

  /// Radius sudut. Default 20 (seragam dengan Pengaturan & Pemberitahuan).
  final double radius;

  /// Ketukan opsional — membungkus kartu dengan `InkWell` ber-ripple.
  final VoidCallback? onTap;

  /// Gradasi latar opsional (mis. kartu gelap). Bila diisi, `color` diabaikan.
  final Gradient? gradient;

  /// Border opsional. Default 1px `colors.edgeSoft`.
  final BoxBorder? border;

  /// Bayangan opsional. Default bayangan lembut `black 0.02 / blur 3 / (0,1)`.
  /// Pass `const []` untuk kartu tanpa bayangan.
  final List<BoxShadow>? shadow;

  const QfSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 20,
    this.onTap,
    this.gradient,
    this.border,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final borderRadius = BorderRadius.circular(radius);

    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? colors.surface : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: border ?? Border.all(color: colors.edgeSoft, width: 1),
        boxShadow:
            shadow ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: padding == null
              ? child
              : Padding(padding: padding!, child: child),
        ),
      ),
    );
  }
}
