import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

enum QfHeatmapDayStatus { completed, missed, upcoming }

class QfHeatmapDay {
  final QfHeatmapDayStatus status;
  final bool isToday;

  const QfHeatmapDay({required this.status, required this.isToday});
}

class QfConsistencyHeatmap extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<QfHeatmapDay> days;
  final double boxSize;
  final double spacing;

  const QfConsistencyHeatmap({
    super.key,
    required this.title,
    this.subtitle,
    required this.days,
    this.boxSize = 16.0,
    this.spacing = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: typography.body.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
            ),
          ],
          const SizedBox(height: QurafySpacing.space3),
          Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: days.map((day) {
              Color boxColor = colors.edgeSoft;
              Border? border;

              switch (day.status) {
                case QfHeatmapDayStatus.completed:
                  boxColor = colors.accentSoft;
                  break;
                case QfHeatmapDayStatus.missed:
                  boxColor = colors.miss;
                  break;
                case QfHeatmapDayStatus.upcoming:
                  boxColor = colors.edgeSoft;
                  break;
              }

              if (day.isToday) {
                border = Border.all(
                  color: colors.muted,
                  width: 1.5, // Thinner border as requested
                );
              }

              return Container(
                width: boxSize,
                height: boxSize,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(4),
                  border: border,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              _buildLegendDot(colors.accentSoft, 'Selesai', colors, typography),
              const SizedBox(width: 12),
              _buildLegendDot(colors.miss, 'Terlewat', colors, typography),
              const SizedBox(width: 12),
              _buildLegendDot(colors.edgeSoft, 'Mendatang', colors, typography),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(
    Color color,
    String label,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.0,
          ),
        ),
      ],
    );
  }
}
