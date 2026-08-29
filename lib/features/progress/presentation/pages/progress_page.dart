import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Perkembangan Khatam',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            'Pantau progres tadabbur harianmu di sini.',
            style: typography.caption.copyWith(color: colors.muted),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Total reading heatmap
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MATRIKS KONSISTENSI',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: List.generate(70, (index) {
                    Color boxColor = colors.edgeSoft;
                    if (index % 7 == 0 || index % 11 == 0) {
                      boxColor = colors.accentSoft;
                    } else if (index % 13 == 0) {
                      boxColor = colors.edge;
                    }
                    return Container(
                      width: 14.0,
                      height: 14.0,
                      decoration: BoxDecoration(
                        color: boxColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Row(
                  children: [
                    _buildLegendDot(
                      colors.accentSoft,
                      'Selesai',
                      colors,
                      typography,
                    ),
                    const SizedBox(width: 12),
                    _buildLegendDot(
                      colors.edge,
                      'Terlewat',
                      colors,
                      typography,
                    ),
                    const SizedBox(width: 12),
                    _buildLegendDot(
                      colors.edgeSoft,
                      'Mendatang',
                      colors,
                      typography,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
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
          style: typography.caption.copyWith(color: colors.muted, fontSize: 10),
        ),
      ],
    );
  }
}
