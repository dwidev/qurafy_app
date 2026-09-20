import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class KhatamAnalyticsCard extends StatelessWidget {
  final VoidCallback? onTap;
  final String? title;
  final int? percent;
  final int? currentDay;
  final int? totalDays;
  final String? streak;
  final String? sisaHari;
  final String? targetKhatam;

  const KhatamAnalyticsCard({
    super.key,
    this.onTap,
    this.title,
    this.percent,
    this.currentDay,
    this.totalDays,
    this.streak,
    this.sisaHari,
    this.targetKhatam,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final progressVal = ((percent ?? 0) / 100.0).clamp(0.0, 1.0);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.edge, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Title & Navigation Indicator
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
                  ),
                  child: Center(
                    child: Icon(
                      LucideIcons.compass,
                      color: colors.accent,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title ?? 'Target Khatam',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 15.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Rencana Khatam Aktif',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.arrowUpRight,
                    color: colors.muted,
                    size: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Progress Metric & Bar
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${percent ?? 0}%',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 26.0,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentDay != null && totalDays != null
                        ? 'Hari $currentDay dari $totalDays hari'
                        : 'selesai dari target',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 13.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              child: LinearProgressIndicator(
                value: progressVal,
                backgroundColor: colors.edgeSoft,
                color: colors.accent,
                minHeight: 7,
              ),
            ),
            const SizedBox(height: 16),

            // Calm 3-Column Micro-Stat Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.edgeSoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Row(
                children: [
                  _buildMetricCol(
                    LucideIcons.flame,
                    'STREAK',
                    streak ?? '0 Hari',
                    colors.accent,
                    colors,
                    typography,
                  ),
                  Container(width: 1, height: 24, color: colors.edge),
                  _buildMetricCol(
                    LucideIcons.clock,
                    'SISA TARGET',
                    sisaHari ?? '30 Hari',
                    colors.muted,
                    colors,
                    typography,
                  ),
                  Container(width: 1, height: 24, color: colors.edge),
                  _buildMetricCol(
                    LucideIcons.calendar,
                    'TARGET SELESAI',
                    targetKhatam ?? '30 Hari lagi',
                    colors.muted,
                    colors,
                    typography,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCol(
    IconData icon,
    String label,
    String value,
    Color iconColor,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: iconColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 9.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: typography.body.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 13.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
