import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class CompletedPlanRecord {
  final String title;
  final String durationText;
  final String finishedDate;
  final int totalMinutes;

  const CompletedPlanRecord({
    required this.title,
    required this.durationText,
    required this.finishedDate,
    required this.totalMinutes,
  });
}

class AllTimeKhatamJourneyCard extends StatelessWidget {
  final int totalKhatamCount;
  final int activePlanDays;
  final List<CompletedPlanRecord> completedPlans;

  const AllTimeKhatamJourneyCard({
    super.key,
    required this.totalKhatamCount,
    required this.activePlanDays,
    required this.completedPlans,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PERJALANAN KHATAM AL-QUR\'AN',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$totalKhatamCount Kali Selesai',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          ...completedPlans.map((plan) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.edgeSoft, width: 1),
                    ),
                    child: Icon(
                      LucideIcons.award,
                      size: 18,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.title,
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Selesai ${plan.finishedDate} • ${plan.durationText}',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${plan.totalMinutes} Jam',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 13.0,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
