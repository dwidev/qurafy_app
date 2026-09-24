import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import 'recovery_plan_sheet.dart';

class MissedScheduleBanner extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;

  const MissedScheduleBanner({super.key, required this.plan, this.overview});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: QurafySpacing.space3),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2024) : colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edge, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(LucideIcons.refreshCw, color: colors.accent, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Terlewat Ditemukan',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sesuaikan jadwalmu agar target khatam tetap tercapai.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () =>
                RecoveryPlanSheet.show(context, plan: plan, overview: overview),
            style: TextButton.styleFrom(
              foregroundColor: colors.accent,
              textStyle: typography.caption.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            child: const Text('Sesuaikan'),
          ),
        ],
      ),
    );
  }
}
