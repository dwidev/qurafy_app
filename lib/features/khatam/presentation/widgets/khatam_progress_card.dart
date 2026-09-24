import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';

class KhatamProgressCard extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;
  final double progressPct;
  final int daysDone;
  final int totalDays;
  final int daysLeft;
  final int currentStreak;

  const KhatamProgressCard({
    super.key,
    required this.plan,
    this.overview,
    required this.progressPct,
    required this.daysDone,
    required this.totalDays,
    required this.daysLeft,
    required this.currentStreak,
  });

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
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
                'PROGRESS',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Target: ${plan.targetDate.day} ${_getMonthName(plan.targetDate.month)} ${plan.targetDate.year}',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hari $daysDone / $totalDays',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                ),
              ),
              Text(
                '${(progressPct * 100).toInt()}%',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progressPct,
              backgroundColor: colors.edgeSoft,
              valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _buildGridItem('Sisa Hari', '$daysLeft hari', colors),
              ),
              Container(width: 1, height: 32, color: colors.edgeSoft),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: QurafySpacing.space3),
                  child: _buildGridItem(
                    'Streak',
                    '$currentStreak hari',
                    colors,
                  ),
                ),
              ),
              Container(width: 1, height: 32, color: colors.edgeSoft),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: QurafySpacing.space3),
                  child: _buildGridItem(
                    'Halaman',
                    '${overview?.readPages ?? 0}/${overview?.totalPages ?? 604}',
                    colors,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGridItem(String label, String value, dynamic colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: colors.faint,
            fontSize: 10.0,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 14.0,
          ),
        ),
      ],
    );
  }
}
