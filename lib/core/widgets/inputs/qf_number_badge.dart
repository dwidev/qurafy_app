import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

/// Badge nomor untuk kontrol berbasis ayat/juz/halaman.
///
/// Menyatukan tiga bentuk nomor yang sebelumnya ditulis terpisah dengan gaya
/// berbeda-beda — kartu surah terpilih, baris hasil pencarian surah, dan kotak
/// nomor juz. Semuanya kini satu bahasa: angka di tengah bidang bersudut
/// lembut, dengan keadaan terpilih dibedakan lewat **gradasi + warna teks**,
/// bukan border tebal.
class QfNumberBadge extends StatelessWidget {
  /// Angka yang ditampilkan.
  final String label;

  /// Ukuran sisi kotak. Default 30 — ukuran baris daftar.
  final double size;

  /// Sudut kotak. Mengikuti ukuran: badge kecil lebih rapat sudutnya.
  final double radius;

  final bool isSelected;

  /// Ukuran huruf angka.
  final double fontSize;

  /// Warna teks khusus saat terpilih. Default `accentDeep` — hijau pekat yang
  /// terbaca di atas `accentSoft` tanpa perlu teks putih di atas blok hijau.
  final Color? selectedForeground;

  const QfNumberBadge({
    super.key,
    required this.label,
    this.size = 30.0,
    this.radius = 8.0,
    this.isSelected = false,
    this.fontSize = 11.5,
    this.selectedForeground,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        // Terpilih: permukaan bergradasi aksen yang senada dengan QfPill
        // terpilih. Tidak terpilih: bahan isian standar, sehingga badge nomor
        // tidak terlihat sebagai kotak abu yang menempel di baris.
        gradient: isSelected
            ? QfFieldSurface.selectedGradientOf(context)
            : QfFieldSurface.gradientOf(context),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: context.typography.label.copyWith(
          color: isSelected
              ? (selectedForeground ?? colors.accentDeep)
              : colors.muted,
          // w500 cukup: ukuran dan warna sudah membedakan keadaan terpilih,
          // jadi bobot tidak perlu ikut menekan.
          fontWeight: FontWeight.w500,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
