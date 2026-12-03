import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

/// Kolom tanggal yang membuka pemilih: label kecil + tanggal besar, dengan
/// satu pil kecil di kanan label.
///
/// Memakai bahan isian standar ([QfFieldSurface]) alih-alih kotak bergaris.
/// Ini penting untuk tanggal "hari ini": versi lama mengecat seluruh kolom
/// dengan `accentSoft` + border `accent` 50% + pil `accent` pekat, sehingga satu
/// kolom dalam rentang menyala jauh lebih keras daripada isian lain di form.
/// Di sini penekanan itu diturunkan menjadi **hanya** pil "Hari ini" — kolomnya
/// sendiri tetap satu bahan dengan field lain.
class QfDateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  /// Tanggal jatuh hari ini — beri pil penanda "Hari ini".
  final bool isToday;

  /// Teks pil kecil di kanan label saat [isToday] bernilai salah
  /// (mis. "90 hari").
  final String? trailing;

  const QfDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.isToday = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: QfFieldSurface(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space3,
            vertical: 11.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.calendar, size: 12.5, color: colors.faint),
                  const SizedBox(width: 5.0),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 11.0,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  if (isToday) ...[
                    const SizedBox(width: 5.0),
                    Flexible(
                      child: QfDateBadge(
                        text: context.l10n.coreTodayLabel,
                        tone: QfDateBadgeTone.accent,
                      ),
                    ),
                  ] else if (trailing != null) ...[
                    const SizedBox(width: 5.0),
                    Flexible(child: QfDateBadge(text: trailing!)),
                  ],
                ],
              ),
              const SizedBox(height: 3.0),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum QfDateBadgeTone { neutral, accent }

/// Pil kecil di dalam [QfDateField] (mis. "Hari ini" / "90 hari").
///
/// Dibungkus [Flexible] oleh pemanggil agar bisa menyusut & memotong teks bila
/// kolom tanggal sempit, bukan meluber keluar.
class QfDateBadge extends StatelessWidget {
  final String text;
  final QfDateBadgeTone tone;

  const QfDateBadge({
    super.key,
    required this.text,
    this.tone = QfDateBadgeTone.neutral,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Nada aksen dibuat "berwarna tapi diam": latar `accentSoft` dengan teks
    // `accentDeep`, bukan pil hijau pekat dengan teks putih. Pada ukuran 9.5px
    // pil pekat terbaca sebagai tombol dan menarik mata lebih dari tanggalnya
    // sendiri — padahal tanggal yang harus dibaca lebih dulu.
    final (background, foreground) = switch (tone) {
      QfDateBadgeTone.accent => (colors.accentSoft, colors.accentDeep),
      QfDateBadgeTone.neutral => (colors.edgeSoft, colors.muted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: typography.caption.copyWith(
          color: foreground,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
