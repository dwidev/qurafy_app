import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Permukaan isian khas Qurafy: gradasi diagonal `edgeSoft` → `surface`.
///
/// Ini satu-satunya tempat "bahan" bidang isian didefinisikan. Dipakai oleh
/// [QfTextField], [QfStepperRow], dan pill pilihan supaya semua bidang yang
/// bisa disentuh untuk mengisi sesuatu terasa berasal dari satu bahan.
///
/// Kenapa gradasi, bukan border:
/// Latar kartu form adalah `surface`. Field yang diisi `surface` + garis tepi
/// membuat satu-satunya yang terlihat adalah garisnya — hasilnya field terbaca
/// sebagai kotak yang digambar di atas kartu. Gradasi yang berakhir di
/// `surface` membuat ujung kanan-bawah menyatu dengan kartu, sehingga yang
/// tersisa hanya sisi kiri-atas yang sedikit lebih dalam: itulah yang membuat
/// bidang terbaca sebagai isian, bukan sebagai bingkai.
class QfFieldSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;

  const QfFieldSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(12.0)),
  });

  /// Gradient yang sama, untuk widget yang butuh memasangnya sendiri
  /// (mis. [InputDecoration] tidak menerima gradient, jadi dipasang lewat
  /// pembungkus).
  static LinearGradient gradientOf(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        colors.edgeSoft.withValues(alpha: isDark ? 0.55 : 0.70),
        colors.surface,
      ],
    );
  }

  /// Gradient untuk pill yang terpilih: hijau paling pucat di kiri-atas,
  /// memudar ke `surface` di kanan-bawah.
  static LinearGradient selectedGradientOf(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        colors.accentFaint,
        Color.alphaBlend(
          colors.accentFaint.withValues(alpha: isDark ? 0.04 : 0.35),
          colors.surface,
        ),
      ],
    );
  }

  /// Varian **horizontal** dari [gradientOf]: mulai `edgeSoft` di kiri, habis
  /// menjadi `surface` di kanan.
  ///
  /// Dipakai oleh bidang lebar yang isinya mengalir seperti teks (mis. kotak
  /// catatan refleksi), bukan kotak isian pendek. Pada bidang selebar itu
  /// gradasi diagonal membuat sudut kanan-bawah terlihat lebih gelap dari
  /// bagian tengahnya — kesan yang salah, karena tidak ada sudut yang perlu
  /// ditonjolkan. Memudar ke kanan saja terbaca sebagai "teks mengalir keluar".
  static LinearGradient horizontalFadeGradientOf(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        colors.edgeSoft.withValues(alpha: isDark ? 0.55 : 0.70),
        colors.surface,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradientOf(context),
        borderRadius: borderRadius,
      ),
      child: child,
    );
  }
}
