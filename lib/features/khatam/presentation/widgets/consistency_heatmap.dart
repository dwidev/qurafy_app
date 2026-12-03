import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

enum HeatmapDayStatus { done, missed, upcoming }

class HeatmapDay {
  final HeatmapDayStatus status;
  final bool isToday;

  const HeatmapDay({required this.status, required this.isToday});
}

class QurafyConsistencyHeatmap extends StatelessWidget {
  final List<HeatmapDay> days;

  const QurafyConsistencyHeatmap({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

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
            l10n.khatamConsistencyTitleUpper,
            style: typography.label.copyWith(
              color: colors.muted,
              letterSpacing: 0.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          // Heatmap grid (14-16px boxes)
          Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            children: days.map((day) {
              Color boxColor = colors.edgeSoft;
              Border? border;

              switch (day.status) {
                case HeatmapDayStatus.done:
                  boxColor = colors.accentSoft;
                  break;
                case HeatmapDayStatus.missed:
                  boxColor = colors
                      .edge; // 1 step darker than edgeSoft/Upcoming per §7.9
                  break;
                case HeatmapDayStatus.upcoming:
                  boxColor = colors.edgeSoft;
                  break;
              }

              if (day.isToday) {
                border = Border.all(
                  color: colors.ink,
                  width: 2.0,
                ); // outline 2px ink per §7.9
              }

              return Container(
                width: 16.0,
                height: 16.0,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(
                    QurafySpacing.radiusSm,
                  ), // radius-sm (4.0)
                  border: border,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: QurafySpacing.space4),
          // Legend below: Done -> Missed -> Upcoming
          Row(
            children: [
              _buildLegendItem(
                context,
                colors.accentSoft,
                l10n.khatamStatusCompleted,
              ),
              const SizedBox(width: QurafySpacing.space3),
              _buildLegendItem(context, colors.edge, l10n.khatamStatusMissed),
              const SizedBox(width: QurafySpacing.space3),
              _buildLegendItem(
                context,
                colors.edgeSoft,
                l10n.khatamStatusUpcoming,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(BuildContext context, Color color, String label) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: typography.caption.copyWith(color: colors.muted)),
      ],
    );
  }
}
