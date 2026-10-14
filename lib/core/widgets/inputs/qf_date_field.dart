import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Kolom tanggal yang bisa diketuk, dengan ikon kalender dan chevron.
///
/// Pola ini sebelumnya disalin di empat layar rencana khatam dengan padding dan
/// radius yang sedikit berbeda; disatukan di sini agar seragam.
class QfDateField extends StatelessWidget {
  /// Label kecil di atas kolom. Boleh `null` bila konteks sudah jelas.
  final String? label;

  /// Teks tanggal yang ditampilkan, mis. `6 September 2026`.
  final String value;

  final VoidCallback onTap;

  /// Elemen tambahan di kanan, mis. chip "Hari Ini".
  final Widget? trailing;

  /// Menandai kolom sebagai nonaktif/placeholder.
  final bool isPlaceholder;

  const QfDateField({
    super.key,
    required this.value,
    required this.onTap,
    this.label,
    this.trailing,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
        ],
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.edge, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.calendar,
                    size: 17,
                    color: isPlaceholder ? colors.faint : colors.accent,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Text(
                    value,
                    style: typography.body.copyWith(
                      color: isPlaceholder ? colors.faint : colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  trailing!,
                  const SizedBox(width: QurafySpacing.space2),
                ],
                Icon(LucideIcons.chevronDown, size: 16, color: colors.faint),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
