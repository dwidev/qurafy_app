import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/ramadan_ambient.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Judul kecil di atas satu kelompok isian atau daftar.
///
/// Satu bentuk untuk seluruh aplikasi: **sentence case, `muted`, w500** — tanpa
/// `toUpperCase()` dan tanpa `letterSpacing`. Ini menggantikan label bergaya
/// "eyebrow" yang sebelumnya ditulis ulang di banyak layar dengan huruf kapital
/// 10px, tracking 0.3–0.8, dan bobot bold. Gaya itu menambah tekanan visual
/// pada teks yang isinya cuma penunjuk arah, dan membuat tinggi baris berbeda
/// antar layar.
///
/// Bila butuh keterangan tambahan di kanan (mis. "12 grup"), isi [trailing];
/// keduanya akan sebaris dengan label di kiri. Saat tema aktif menyertakan
/// [RamadanThemeMarker], aksen vektor [RamadanCrescentStarMark] tampil halus
/// di depan label tanpa mengubah tata letak di luar mode Ramadan.
class QfSectionLabel extends StatelessWidget {
  final String text;

  /// Widget kecil di ujung kanan baris, mis. jumlah item.
  final Widget? trailing;

  /// Bila diisi, ikon `i` kecil muncul tepat di sebelah kanan [text].
  final VoidCallback? onInfo;

  const QfSectionLabel(this.text, {super.key, this.trailing, this.onInfo});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isRamadan = RamadanThemeMarker.isActiveIn(context);

    final label = Text(
      text,
      style: typography.body.copyWith(
        color: colors.muted,
        fontSize: 13.0,
        fontWeight: FontWeight.w500,
      ),
    );

    if (trailing == null && onInfo == null) {
      if (!isRamadan) return label;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RamadanCrescentStarMark(size: 13.0),
          const SizedBox(width: 6.0),
          Flexible(child: label),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isRamadan) ...[
                const RamadanCrescentStarMark(size: 13.0),
                const SizedBox(width: 6.0),
              ],
              Flexible(child: label),
              if (onInfo != null) ...[
                const SizedBox(width: 4.0),
                Semantics(
                  label: context.l10n.coreSectionInfoSemantic(text),
                  button: true,
                  child: InkWell(
                    onTap: onInfo,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Icon(
                        LucideIcons.info,
                        size: 14.0,
                        color: colors.faint,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          isRamadan ? const SizedBox(width: 8.0) : const Spacer(),
          Flexible(child: trailing!),
        ],
      ],
    );
  }
}
