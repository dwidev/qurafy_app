import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_cycle_calendar.dart';
import '../../domain/haid_preview_store.dart';
import 'haid_date_formatter.dart';
import 'haid_palette.dart';

/// Bagian "Catatan siklus" dengan kartu riwayat feminin yang modern, lega,
/// dan mudah dipindai: emblem tetes rose lembut, rentang tanggal tegas,
/// jarak antar-siklus, pil durasi, serta batang durasi proporsional rose-merah.
class HaidChronicleSection extends StatelessWidget {
  final HaidPreviewStore store;

  const HaidChronicleSection({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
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
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (history.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: palette.roseSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(color: palette.roseBorder, width: 1.0),
                ),
                child: Text(
                  l10n.haidChronicleCount(history.length),
                  style: typography.caption.copyWith(
                    color: palette.roseInk,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        if (history.isEmpty)
          QfSurfaceCard(
            radius: 20.0,
            shadow: const [],
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.heroBlushStart, palette.heroBlushEnd],
            ),
            border: Border.all(color: palette.roseBorder, width: 1.0),
            padding: const EdgeInsets.all(QurafySpacing.space5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38.0,
                  height: 38.0,
                  decoration: BoxDecoration(
                    color: palette.roseSoft,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Icon(
                    LucideIcons.calendar,
                    size: 17.0,
                    color: palette.periodRed,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.haidChronicleEmpty,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space1),
                      Text(
                        l10n.haidChronicleEmptyHint,
                        style: typography.caption.copyWith(
                          color: palette.roseMuted,
                          fontSize: 13.0,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          for (var i = history.length - 1; i >= 0; i--)
            Padding(
              padding: EdgeInsets.only(
                top: i == history.length - 1 ? 0.0 : QurafySpacing.space3,
              ),
              child: _ChronicleCard(
                cycle: history[i],
                intervalDays: intervals[i],
                scaleDays: scaleDays,
              ),
            ),
      ],
    );
  }
}

/// Kartu riwayat tunggal satu siklus haid dengan badge durasi dan batang
/// proporsional rose-merah lembut.
class _ChronicleCard extends StatelessWidget {
  final HaidCycle cycle;
  final int? intervalDays;
  final int scaleDays;

  const _ChronicleCard({
    required this.cycle,
    required this.intervalDays,
    required this.scaleDays,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final barFraction = (cycle.days / scaleDays).clamp(0.12, 1.0);

    return QfSurfaceCard(
      radius: 18.0,
      border: Border.all(color: palette.roseBorder, width: 1.0),
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38.0,
                height: 38.0,
                decoration: BoxDecoration(
                  color: palette.roseSoft,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Icon(
                  LucideIcons.droplet,
                  size: 16.0,
                  color: palette.periodRed,
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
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
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (intervalDays != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        l10n.haidChronicleInterval(intervalDays!),
                        style: typography.caption.copyWith(
                          color: palette.roseMuted,
                          fontSize: 12.0,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11.0,
                  vertical: 5.0,
                ),
                decoration: BoxDecoration(
                  color: palette.roseSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(color: palette.roseBorder, width: 1.0),
                ),
                child: Text(
                  l10n.haidDaysCount(cycle.days),
                  style: typography.label.copyWith(
                    color: palette.roseInk,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: SizedBox(
              height: 5.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: palette.roseTrack),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: barFraction,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [palette.periodRed, palette.ctaStart],
                        ),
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
