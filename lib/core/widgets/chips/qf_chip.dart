import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

enum QfChipVariant { neutral, completed, missed, activeToday }

enum QfChipShape { pill, square }

class QfChip extends StatelessWidget {
  final String label;
  final Widget? icon;
  final QfChipVariant variant;
  final QfChipShape shape;

  const QfChip({
    super.key,
    required this.label,
    this.icon,
    this.variant = QfChipVariant.neutral,
    this.shape = QfChipShape.pill,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Resolve variant styling
    Color bg = colors.edgeSoft;
    Color textColor = colors.body;
    Border? border;

    switch (variant) {
      case QfChipVariant.neutral:
        bg = colors.edgeSoft;
        textColor = colors.body;
        break;
      case QfChipVariant.completed:
        bg = colors.accentSoft;
        textColor = colors.accent;
        break;
      case QfChipVariant.missed:
        bg = colors.edge; // netral gray, BUKAN merah per section 7.4 & 8.3
        textColor = colors.muted;
        break;
      case QfChipVariant.activeToday:
        bg = colors.surface;
        textColor = colors.ink;
        border = Border.all(color: colors.ink, width: 1.2);
        break;
    }

    // Resolve shape
    final borderRadius = shape == QfChipShape.pill
        ? BorderRadius.circular(100) // pill penuh (Section 7.4)
        : BorderRadius.circular(QurafySpacing.radiusSm); // radius-sm (4.0)

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: border,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 4)],
          Text(
            label,
            style: typography.caption.copyWith(
              color: textColor,
              // Badge status menyatakan keadaan, bukan menaikkan nada suara:
              // bobot w500 dan tanpa tracking. Sebelumnya bold 10px dengan
              // `letterSpacing 0.5`, yang membuat setiap badge berteriak
              // melebihi judul di sebelahnya.
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
