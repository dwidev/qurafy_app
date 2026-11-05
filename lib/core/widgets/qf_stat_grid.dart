import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QfStatItem {
  final IconData icon;
  final String label;
  final String value;

  const QfStatItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}

class QfStatGrid extends StatelessWidget {
  final List<QfStatItem> stats;
  final String? bottomInfoLabel;

  const QfStatGrid({super.key, required this.stats, this.bottomInfoLabel});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(
          QurafySpacing.radiusLg,
        ), // Elevated card (12)
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Metrik Grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: stats.map((stat) {
              return Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top line: icon + label (caption, muted, uppercase-tracking tipis)
                    Row(
                      children: [
                        Icon(stat.icon, size: 16, color: colors.faint),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            // Sentence case, tanpa tracking: label metrik hanya
                            // penunjuk, bukan judul. Huruf kapital ber-tracking
                            // di sini membuatnya bersaing dengan angka di
                            // bawahnya.
                            stat.label,
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontWeight: FontWeight.w500,
                              fontSize: 12.0,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: QurafySpacing.space1),
                    // Bottom line: value (body bold or heading kecil, ink)
                    Text(
                      stat.value,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          // Optional bottom info row
          if (bottomInfoLabel != null) ...[
            const SizedBox(height: QurafySpacing.space3),
            const Divider(),
            const SizedBox(height: QurafySpacing.space2),
            QfChip(
              label: bottomInfoLabel!,
              variant: QfChipVariant.neutral,
              shape: QfChipShape.square,
            ),
          ],
        ],
      ),
    );
  }
}
