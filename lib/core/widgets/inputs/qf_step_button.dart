import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

/// Tombol bulat `−`/`+` untuk stepper: gradasi lembut, tanpa kotak bergaris.
///
/// Diekspos agar halaman yang butuh mengatur sendiri susunan stepper-nya
/// (label, kolom satuan, dsb.) tetap bisa memakai tombol yang sama dengan
/// [QfStepperRow], tanpa menyalin gayanya.
class QfStepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final double size;

  const QfStepButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.enabled = true,
    this.size = 32.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: QfFieldSurface.gradientOf(context),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 15.0,
          color: enabled ? colors.muted : colors.faint,
        ),
      ),
    );
  }
}
