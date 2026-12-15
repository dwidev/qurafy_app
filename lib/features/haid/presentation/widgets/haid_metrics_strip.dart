import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/haid_preview_store.dart';
import 'haid_date_formatter.dart';
import 'haid_palette.dart';

/// Dua metrik ringkas siklus yang diletakkan terbuka dengan garis pemisah
/// rose lembut agar ritme halaman tetap lega dan variatif.
class HaidMetricsStrip extends StatelessWidget {
  final HaidPreviewStore store;

  const HaidMetricsStrip({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = HaidPalette.of(context);
    final rightLabel = store.isActive
        ? l10n.haidMetricStartedOn
        : l10n.haidMetricAveragePeriod;
    final rightValue = store.isActive && store.activeStart != null
        ? HaidDateFormatter.dayMonth(context, store.activeStart!)
        : store.history.isEmpty
        ? l10n.haidMetricUnavailable
        : l10n.haidDaysCount(store.averagePeriodDays);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: QurafySpacing.space4,
        horizontal: QurafySpacing.space1,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: palette.roseBorder),
          bottom: BorderSide(color: palette.roseBorder),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetricColumn(
                label: l10n.haidAverageCycle,
                value: l10n.haidDaysCount(store.averageCycleDays),
              ),
            ),
            VerticalDivider(
              width: QurafySpacing.space6,
              thickness: 1.0,
              color: palette.roseBorder,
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
    final palette = HaidPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: palette.roseMuted,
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
