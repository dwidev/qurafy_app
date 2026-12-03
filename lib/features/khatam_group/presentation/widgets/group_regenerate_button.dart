import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Tombol "Susun ulang" (regenerate papan giliran) yang dipakai ulang di
/// layar Detail grup dan halaman Papan giliran.
///
/// Menampilkan ikon putar + label "Susun ulang" dengan gaya outline aksen;
/// saat [loading] `true`, label diganti spinner kecil dan tombol dinonaktifkan.
class RegenerateButton extends StatelessWidget {
  /// Sedang membangun ulang papan → tampilkan spinner & nonaktifkan.
  final bool loading;

  /// Dipanggil saat ditekan (diabaikan bila [loading]).
  final VoidCallback? onTap;

  /// Tinggi tombol. Bawaan 30.0 (konsisten dengan baris "Bagian terbuka").
  final double height;

  const RegenerateButton({
    super.key,
    required this.loading,
    this.onTap,
    this.height = 30.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: loading ? null : onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.accent,
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(
            color: colors.accent.withValues(alpha: 0.55),
            width: 1.0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
          ),
        ),
        child: loading
            ? SizedBox(
                width: 14.0,
                height: 14.0,
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: colors.accent,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.refreshCw, size: 13.0, color: colors.accent),
                  const SizedBox(width: 5.0),
                  Text(
                    context.l10n.khatamGroupRegenerate,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      color: colors.accent,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
