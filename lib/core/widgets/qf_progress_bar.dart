import 'package:flutter/material.dart';

import '../extensions/context_extension.dart';

/// Hijau segar Qurafy untuk bilah progres: `#22C55E` → `#15803D` di mode
/// terang, `#86EFAC` → `#22C55E` di mode gelap.
///
/// Diekspos sebagai fungsi supaya bagian lain yang ingin "terlihat seperti
/// progres Qurafy" — mis. batang grafik bacaan — memakai warna yang sama
/// persis, bukan menyalin nilai hex dan perlahan melenceng.
///
/// Arah bawaannya kiri→kanan. Pemakai vertikal (batang grafik) cukup memanggil
/// dengan [begin]/[end] sendiri.
LinearGradient qfProgressGradient({
  required bool isDark,
  Alignment begin = Alignment.centerLeft,
  Alignment end = Alignment.centerRight,
}) {
  return LinearGradient(
    begin: begin,
    end: end,
    colors: isDark
        ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
        : const [Color(0xFF22C55E), Color(0xFF15803D)],
  );
}

/// Bilah progres horizontal khas Qurafy dengan gradasi hijau segar.
///
/// Menyajikan visual progres capaian bacaan dengan gradasi emerald segar
/// (`#22C55E` → `#15803D` di mode terang, `#86EFAC` → `#22C55E` di mode gelap)
/// dan ujung berkapsul halus.
class QfProgressBar extends StatelessWidget {
  /// Nilai progres dalam rentang 0.0 sampai 1.0.
  final double value;

  /// Tinggi bilah progres. Bawaan 6.0px sesuai token design system §7.6.
  final double height;

  /// Warna latar bilah yang belum terisi. Bawaan `colors.edgeSoft`.
  final Color? backgroundColor;

  /// Gradasi kustom untuk bagian terisi (opsional). Bawaan gradasi hijau Qurafy.
  final Gradient? gradient;

  /// Radius sudut kapsul. Bawaan 100.0 (pill).
  final BorderRadiusGeometry? borderRadius;

  const QfProgressBar({
    super.key,
    required this.value,
    this.height = 6.0,
    this.backgroundColor,
    this.gradient,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final effectiveRadius = borderRadius ?? BorderRadius.circular(100.0);
    final clamped = value.clamp(0.0, 1.0);

    final effectiveGradient = gradient ?? qfProgressGradient(isDark: isDark);

    return Container(
      height: height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.edgeSoft,
        borderRadius: effectiveRadius,
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: clamped,
        child: Container(
          decoration: BoxDecoration(gradient: effectiveGradient),
        ),
      ),
    );
  }
}
