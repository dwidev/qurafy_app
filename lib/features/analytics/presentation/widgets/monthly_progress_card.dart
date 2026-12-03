import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';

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
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final pct = completionPercentage.clamp(0, 100);

    return QfSurfaceCard(
      radius: 16,
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.analyticsMonthProgressLabel,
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
          QfProgressBar(value: pct / 100.0, height: 7.0),
          const SizedBox(height: 8),
          Text(
            l10n.analyticsMonthPagesRead(totalPagesRead),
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
