import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Bayangan standar kartu Qurafy — satu nilai untuk seluruh aplikasi.
///
/// Kartu terbaca terangkat dari `paper` karena bayangan ini, bukan karena
/// garis tepinya. Nilainya dipakai `QfSurfaceCard` dan `QfFormCard` supaya
/// semua kartu punya tinggi yang sama; jangan menulis `BoxShadow` sendiri di
/// layar, kecuali kartu itu memang mengambang (sheet/dialog) atau perlu nada
/// khusus seperti kartu "hari ini" di timeline.
///
/// Di tema gelap alpha-nya jauh lebih besar: bayangan hitam di atas permukaan
/// gelap butuh kekuatan lebih untuk tetap terbaca, bukan malah menghilang.
List<BoxShadow> qfCardShadow(BuildContext context) {
  final isDark = context.theme.brightness == Brightness.dark;
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.045),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}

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

  /// Warna latar. Default `colors.surface`. Diabaikan bila [gradient] diisi.
  ///
  /// Dipakai kartu yang perlu nada latar sendiri tanpa mengubah bentuknya —
  /// mis. kartu "hari ini" di timeline rencana yang berlatar hijau sangat muda.
  final Color? color;

  /// Gradasi latar opsional (mis. kartu gelap). Bila diisi, [color] diabaikan.
  final Gradient? gradient;

  /// Border opsional. Default 1px `colors.edgeSoft`.
  final BoxBorder? border;

  /// Bayangan opsional. Default [qfCardShadow] (blur 20, offset (0, 8)).
  /// Pass `const []` untuk kartu tanpa bayangan.
  final List<BoxShadow>? shadow;

  const QfSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 20,
    this.onTap,
    this.color,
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
        color: gradient == null ? (color ?? colors.surface) : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: border ?? Border.all(color: colors.edgeSoft, width: 1),
        // Bayangan lembut yang benar-benar terbaca sebagai ketinggian kartu.
        //
        // Sebelumnya `alpha 0.02 / blur 3` — nyaris tak terlihat, sehingga
        // kartu terbaca menempel datar di atas `paper` dan hanya garis
        // tepinya yang memberi bentuk.
        boxShadow: shadow ?? qfCardShadow(context),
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
