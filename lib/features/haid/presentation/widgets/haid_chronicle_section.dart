import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_cycle_calendar.dart';
import '../../domain/haid_preview_store.dart';
import 'haid_date_formatter.dart';
import 'haid_palette.dart';

/// Bagian "Catatan siklus" dengan kartu riwayat bersih khas Qurafy dan aksen
/// merah selektif pada penanda haid: emblem tetes merah lembut, pil durasi,
/// dan batang durasi proporsional di atas track netral.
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
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Text(
                  l10n.haidChronicleCount(history.length),
                  style: typography.caption.copyWith(
                    color: colors.muted,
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
            padding: const EdgeInsets.all(QurafySpacing.space5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38.0,
                  height: 38.0,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Icon(
                    LucideIcons.calendar,
                    size: 17.0,
                    color: colors.muted,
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
                          color: colors.muted,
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

/// Kartu riwayat tunggal satu siklus haid di atas permukaan netral Qurafy
/// dengan aksen merah selektif pada ikon tetes, pil durasi, dan batang durasi.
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
                  color: palette.periodSoft,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Icon(
                  LucideIcons.droplet,
                  size: 16.0,
                  color: palette.periodAccent,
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
                          color: colors.muted,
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
                  color: palette.periodSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(
                    color: palette.periodSoftBorder,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  l10n.haidDaysCount(cycle.days),
                  style: typography.label.copyWith(
                    color: palette.periodInk,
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
                  ColoredBox(color: colors.edgeSoft),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: barFraction,
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.periodFill,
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
