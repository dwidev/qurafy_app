import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'chip.dart';

class QurafyStatItem {
  final IconData icon;
  final String label;
  final String value;

  const QurafyStatItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}

class QurafyStatGrid extends StatelessWidget {
  final List<QurafyStatItem> stats;
  final String? bottomInfoLabel;

  const QurafyStatGrid({
    super.key,
    required this.stats,
    this.bottomInfoLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg), // Elevated card (12)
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
                            stat.label.toUpperCase(),
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              letterSpacing: 0.5,
                              fontWeight: FontWeight.w500,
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
            QurafyChip(
              label: bottomInfoLabel!,
              variant: QurafyChipVariant.neutral,
              shape: QurafyChipShape.square,
            ),
          ],
        ],
      ),
    );
  }
}
