import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_cycle_calendar.dart';
import '../../domain/haid_preview_store.dart';
import 'haid_date_formatter.dart';

/// Daftar riwayat siklus bergaya editorial terbuka di atas `paper`, dilengkapi
/// jarak antar-siklus, durasi tabular, batang proporsional monokrom, serta
/// keadaan kosong yang jelas dan menuntun aksi berikutnya.
class HaidChronicleSection extends StatelessWidget {
  final HaidPreviewStore store;

  const HaidChronicleSection({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final history = store.history;
    final intervals = HaidCycleCalendar.cycleIntervals(history);
    final scaleDays = store.historyScaleDays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.haidChronicleHeading,
                style: typography.label.copyWith(
                  color: colors.ink,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (history.isNotEmpty)
              Text(
                l10n.haidChronicleCount(history.length),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        if (history.isEmpty)
          QfSurfaceCard(
            radius: 18.0,
            shadow: const [],
            padding: const EdgeInsets.all(QurafySpacing.space5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.haidChronicleEmpty,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space1),
                Text(
                  l10n.haidChronicleEmptyHint,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 13.0,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          )
        else
          for (var i = history.length - 1; i >= 0; i--)
            _ChronicleRow(
              cycle: history[i],
              intervalDays: intervals[i],
              scaleDays: scaleDays,
              showTopDivider: i < history.length - 1,
            ),
      ],
    );
  }
}

class _ChronicleRow extends StatelessWidget {
  final HaidCycle cycle;
  final int? intervalDays;
  final int scaleDays;
  final bool showTopDivider;

  const _ChronicleRow({
    required this.cycle,
    required this.intervalDays,
    required this.scaleDays,
    required this.showTopDivider,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final barFraction = (cycle.days / scaleDays).clamp(0.10, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
      decoration: showTopDivider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: colors.edgeSoft)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.haidHistoryRange(
                        HaidDateFormatter.dayMonth(context, cycle.start),
                        HaidDateFormatter.dayMonth(context, cycle.end),
                      ),
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 15.0,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    if (intervalDays != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        l10n.haidChronicleInterval(intervalDays!),
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Text(
                l10n.haidDaysCount(cycle.days),
                style: typography.label.copyWith(
                  color: colors.ink,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: SizedBox(
              height: 4.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: colors.edgeSoft),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: barFraction,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.body.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
