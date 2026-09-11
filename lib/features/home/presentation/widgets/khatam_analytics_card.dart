import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class KhatamAnalyticsCard extends StatelessWidget {
  final VoidCallback? onTap;
  final String? title;
  final int? percent;
  final String? streak;
  final String? sisaHari;
  final String? targetKhatam;

  const KhatamAnalyticsCard({
    super.key,
    this.onTap,
    this.title,
    this.percent,
    this.streak,
    this.sisaHari,
    this.targetKhatam,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final progressVal = ((percent ?? 0) / 100.0).clamp(0.0, 1.0);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.edgeSoft, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF45220C)
                        : const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Icon(
                      LucideIcons.sparkles,
                      color: Color(0xFFF97316),
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title ?? 'Target Khatam',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 15,
                    ),
                  ),
                ),
                Icon(LucideIcons.chevronRight, color: colors.muted, size: 16),
              ],
            ),
            const SizedBox(height: QurafySpacing.space4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${percent ?? 0}%',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'selesai dari target',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2),
            ClipRRect(
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              child: LinearProgressIndicator(
                value: progressVal,
                backgroundColor: colors.edgeSoft,
                color: colors.chart,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            const Divider(),
            const SizedBox(height: QurafySpacing.space3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricCol(
                  LucideIcons.flame,
                  'Streak',
                  streak ?? '0 hari',
                  const Color(0xFFF97316),
                  colors,
                  typography,
                ),
                _buildMetricCol(
                  LucideIcons.book,
                  'Sisa target',
                  sisaHari ?? '30 hari',
                  colors.muted,
                  colors,
                  typography,
                ),
                _buildMetricCol(
                  LucideIcons.calendar,
                  'Target khatam',
                  targetKhatam ?? '30 hari lagi',
                  colors.muted,
                  colors,
                  typography,
                ),
              ],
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: typography.body.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
