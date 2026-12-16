import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../bloc/haid_state.dart';
import 'haid_date_formatter.dart';

/// Dua metrik ringkas siklus yang diletakkan terbuka dengan garis pemisah
/// netral khas Qurafy agar ritme halaman tetap lega dan variatif.
class HaidMetricsStrip extends StatelessWidget {
  final HaidState state;

  const HaidMetricsStrip({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final rightLabel = state.isActive
        ? l10n.haidMetricStartedOn
        : l10n.haidMetricAveragePeriod;
    final rightValue = state.isActive && state.activeStart != null
        ? HaidDateFormatter.dayMonth(context, state.activeStart!)
        : state.history.isEmpty
        ? l10n.haidMetricUnavailable
        : l10n.haidDaysCount(state.averagePeriodDays);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: QurafySpacing.space4,
        horizontal: QurafySpacing.space1,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.edge),
          bottom: BorderSide(color: colors.edge),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetricColumn(
                label: l10n.haidAverageCycle,
                value: l10n.haidDaysCount(state.averageCycleDays),
              ),
            ),
            VerticalDivider(
              width: QurafySpacing.space6,
              thickness: 1.0,
              color: colors.edge,
            ),
            Expanded(
              child: _MetricColumn(label: rightLabel, value: rightValue),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;

  const _MetricColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.0,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6.0),
        Text(
          value,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
            height: 1.2,
            letterSpacing: -0.3,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
