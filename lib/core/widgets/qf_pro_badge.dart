import 'package:flutter/material.dart';

import '../extensions/context_extension.dart';

/// Badge kecil "PRO" untuk profil, tombol fitur Pro, dll.
/// Warna: aksen pada background `accentSoft` — netral sesuai AGENTS.md.
class QfProBadge extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? padding;

  const QfProBadge({super.key, this.size = 14.0, this.padding});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding:
          padding ??
          EdgeInsets.symmetric(horizontal: size * 0.7, vertical: size * 0.25),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(size * 0.6),
      ),
      child: Text(
        'PRO',
        style: typo.label.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: colors.accent,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
