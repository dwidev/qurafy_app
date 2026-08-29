import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class TodayScheduleCard extends StatelessWidget {
  final int dayNumber;
  final int totalDays;
  final String pagesRange;
  final double progress;
  final bool isCompleted;
  final VoidCallback? onContinue;

  const TodayScheduleCard({
    super.key,
    required this.dayNumber,
    required this.totalDays,
    required this.pagesRange,
    required this.progress,
    required this.isCompleted,
    this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: isCompleted ? colors.accentSoft : colors.surface,
        borderRadius: BorderRadius.circular(
          QurafySpacing.radiusLg,
        ), // radius-lg (12)
        border: Border.all(
          color: isCompleted
              ? colors.accent.withValues(alpha: 0.3)
              : colors.edgeSoft,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hari $dayNumber dari $totalDays',
                style: typography.label.copyWith(color: colors.muted),
              ),
              if (isCompleted)
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: colors.accent,
                    ),
                    const SizedBox(width: QurafySpacing.space1),
                    Text(
                      'Selesai hari ini',
                      style: typography.caption.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            pagesRange,
            style: typography.heading.copyWith(color: colors.ink),
          ),
          const SizedBox(height: QurafySpacing.space3),
          // Progress bar (Section 7.6)
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: colors.edgeSoft,
              color: colors.chart, // token chart
              minHeight: 6,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          if (!isCompleted)
            SizedBox(
              width: double.infinity,
              child: QfButton(
                onPressed: onContinue,
                variant: QfButtonVariant.primary,
                size: QfButtonSize.lg, // CTA penuh mobile = lg (48dp, semibold)
                label: 'Lanjutkan Membaca',
              ),
            ),
        ],
      ),
    );
  }
}
