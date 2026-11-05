import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Permukaan gelap khas Khatam Plan: gradasi diagonal `planSurfaceStart` →
/// `planSurfaceEnd` dengan border tipis dan bayangan lembut.
///
/// Ini satu-satunya tempat gradasi gelap khatam didefinisikan. Kartu target di
/// dashboard, sheet regenerate, dan halaman buat rencana semuanya memakai
/// widget ini supaya tidak lagi menyalin warna hex di masing-masing file.
class QfPlanSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Bila `false`, kartu mengikuti lebar isinya (dipakai elemen ringkas
  /// seperti toast). Default melebar penuh seperti kartu target.
  final bool expandWidth;

  const QfPlanSurface({
    super.key,
    required this.child,
    this.padding = QurafySpacing.all4,
    this.radius = 20.0,
    this.expandWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: expandWidth ? double.infinity : null,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
        ),
        border: Border.all(color: colors.planSurfaceBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
