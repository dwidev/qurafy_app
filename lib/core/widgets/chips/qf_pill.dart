import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

/// Pill pilihan standar Qurafy — dipakai untuk kategori, waktu, durasi, dan
/// semua pilihan berbentuk deret.
///
/// Kedua keadaan bergradasi, hanya nadanya berbeda:
/// - terpilih   : `accentFaint` → `surface`, plus titik accent kecil
/// - tidak      : `edgeSoft`     → `surface`
///
/// Karena semua pill punya arah gradasi yang sama dan berakhir di `surface`,
/// deretannya terbaca sebagai satu bahan — tidak ada pill datar yang menyela
/// di antara yang bergradasi.
class QfPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// Ikon/penanda kecil di kiri label. Opsional — pill kategori tidak butuh,
  /// pill alasan jeda butuh ikon agar alasan terbaca sekilas.
  final Widget? leading;

  /// Batasi lebar label dan potong dengan elipsis.
  ///
  /// Label panjang ("Safar & perjalanan") di dalam kartu sempit akan
  /// mendorong pill keluar baris kalau dibiarkan; ini menjaga satu baris.
  final double? maxWidth;

  /// Versi lebih rapat: padding dan huruf mengecil satu tingkat.
  ///
  /// Dipakai saat pill hanya jadi pemilih sekunder di dalam kartu (mis. sumber
  /// tafsir), bukan pilihan utama yang harus langsung terlihat.
  final bool dense;

  /// Matikan pill tanpa menyembunyikannya.
  ///
  /// Dipakai saat satu pilihan ada di daftar tetapi belum boleh diambil
  /// (mis. tanggal yang sudah lewat). Pill tetap terbaca — tidak dikaburkan —
  /// hanya turun ke nada paling pucat dan berhenti merespons sentuhan.
  final bool enabled;

  const QfPill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.leading,
    this.maxWidth,
    this.enabled = true,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: dense
            ? const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0)
            : const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        decoration: BoxDecoration(
          gradient: isSelected
              ? QfFieldSurface.selectedGradientOf(context)
              : QfFieldSurface.gradientOf(context),
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          // Garis setipis mungkin, hanya untuk menutup tepi gradasi agar tidak
          // terlihat "terpotong" di pojok. Tidak dipakai sebagai penanda.
          border: isSelected
              ? Border.all(
                  color: colors.accent.withValues(alpha: isDark ? 0.14 : 0.10),
                  width: 1.0,
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Titik kecil penanda aktif — pengganti border tebal.
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: isSelected ? 5.0 : 0.0,
              height: 5.0,
              margin: EdgeInsets.only(right: isSelected ? 6.0 : 0.0),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
            ),
            if (leading != null) ...[leading!, const SizedBox(width: 6.0)],
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typo.caption.copyWith(
                color: !enabled
                    ? colors.faint
                    : isSelected
                    ? colors.ink.withValues(alpha: 0.90)
                    : colors.muted.withValues(alpha: 0.90),
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                fontSize: dense ? 11.5 : 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
