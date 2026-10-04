import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class MonthlyProgressCard extends StatelessWidget {
  final int completionPercentage;
  final int totalPagesRead;

  const MonthlyProgressCard({
    super.key,
    required this.completionPercentage,
    required this.totalPagesRead,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final pct = completionPercentage.clamp(0, 100);

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'KEMAJUAN BULANAN',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$pct%',
                style: typography.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 14.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: LinearProgressIndicator(
              value: pct / 100.0,
              backgroundColor: colors.edgeSoft,
              color: colors.chart,
              minHeight: 7,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$totalPagesRead halaman terbaca bulan ini',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
