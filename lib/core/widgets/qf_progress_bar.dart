import 'package:flutter/material.dart';

import '../extensions/context_extension.dart';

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

    final effectiveGradient =
        gradient ??
        LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: isDark
              ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
              : const [Color(0xFF22C55E), Color(0xFF15803D)],
        );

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
