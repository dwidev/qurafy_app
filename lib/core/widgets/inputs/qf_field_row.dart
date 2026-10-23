import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Baris isian ringkas: label di kiri, nilai + chevron di kanan.
///
/// Dipakai untuk isian yang membuka sheet/pemilih (mis. ikon, tanggal, surah)
/// supaya tidak ada kotak input yang bertumpuk di dalam kartu form.
class QfFieldRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? leading;
  final VoidCallback? onTap;

  const QfFieldRow({
    super.key,
    required this.label,
    this.value,
    this.leading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final shown = (value == null || value!.isEmpty) ? null : value;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: QurafySpacing.space2),
          ],
          Text(
            label,
            style: typo.body.copyWith(
              color: colors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              shown ?? '',
              textAlign: TextAlign.end,
              style: typo.body.copyWith(
                fontSize: 13.5,
                fontWeight: shown != null ? FontWeight.w500 : FontWeight.w400,
                color: shown != null ? colors.ink : colors.faint,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4.0),
            Icon(LucideIcons.chevronRight, size: 15.0, color: colors.faint),
          ],
        ],
      ),
    );
  }
}
