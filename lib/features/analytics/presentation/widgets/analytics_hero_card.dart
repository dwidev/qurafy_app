import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

class AnalyticsMetricItem {
  final String label;
  final String value;

  const AnalyticsMetricItem({required this.label, required this.value});
}

class AnalyticsHeroCard extends StatelessWidget {
  final String dateRange;
  final String primaryValue;
  final String primaryUnit;
  final String subtitle;
  final String? percentageDeltaText;
  final bool isPositiveDelta;
  final List<AnalyticsMetricItem> metrics;

  const AnalyticsHeroCard({
    super.key,
    required this.dateRange,
    required this.primaryValue,
    required this.primaryUnit,
    required this.subtitle,
    this.percentageDeltaText,
    this.isPositiveDelta = true,
    required this.metrics,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SizedBox(
      width: double.infinity,
      child: QfSurfaceCard(
        radius: 16,
        padding: const EdgeInsets.all(QurafySpacing.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateRange.toUpperCase(),
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontWeight: FontWeight.bold,
                    fontSize: 10.5,
                    letterSpacing: 0.8,
                  ),
                ),
                if (percentageDeltaText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isPositiveDelta
                          ? colors.accentSoft
                          : colors.edgeSoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isPositiveDelta
                            ? colors.accent.withValues(alpha: 0.3)
                            : colors.edge,
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPositiveDelta
                              ? LucideIcons.trendingUp
                              : LucideIcons.trendingDown,
                          size: 11,
                          color: isPositiveDelta ? colors.accent : colors.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          percentageDeltaText!,
                          style: typography.caption.copyWith(
                            color: isPositiveDelta
                                ? colors.accent
                                : colors.muted,
                            fontWeight: FontWeight.bold,
                            fontSize: 11.0,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  primaryValue,
                  style: typography.fontVoice.copyWith(
                    fontSize: 36.0,
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  primaryUnit,
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.w500,
                    fontSize: 15.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 13.0,
              ),
            ),
            if (metrics.isNotEmpty) ...[
              const SizedBox(height: 16),
              Divider(color: colors.edgeSoft, height: 1),
              const SizedBox(height: 12),
              Row(
                children: metrics.asMap().entries.map((entry) {
                  final item = entry.value;
                  return Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label.toUpperCase(),
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 10.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.value,
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 14.0,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
