import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/yearly_analytics.dart';

class YearlyMonthGrid extends StatelessWidget {
  final List<YearlyMonthBucket> months;
  final ValueChanged<YearlyMonthBucket>? onMonthTap;

  const YearlyMonthGrid({super.key, required this.months, this.onMonthTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typo = context.typography;
    final activeCount = months.where((m) => m.isAvailable).length;
    final maxSeconds = months
        .where((m) => m.isAvailable && m.totalDuration != null)
        .map((m) => m.totalDuration!.seconds)
        .fold<int>(0, math.max);

    return QfSurfaceCard(
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.analyticsYearlyBreakdownLabel,
                      style: typo.caption.copyWith(
                        color: colors.faint,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.analyticsYearlyBreakdownHint,
                      style: typo.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.0,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: Text(
                    l10n.analyticsYearlyActiveCount(activeCount),
                    style: typo.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: colors.edgeSoft, height: 1),
          if (maxSeconds > 0) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                14,
                QurafySpacing.space4,
                6,
              ),
              child: SizedBox(
                height: 54,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: months.map((m) {
                    final v = m.totalDuration?.seconds ?? 0;
                    final ratio = maxSeconds == 0
                        ? 0.0
                        : (v / maxSeconds).clamp(0.0, 1.0);
                    final isAvailable = m.isAvailable;
                    final hasActivity = v > 0;
                    final barH = isAvailable
                        ? (ratio * 44).clamp(6.0, 44.0)
                        : 6.0;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            height: barH,
                            decoration: BoxDecoration(
                              color: !hasActivity
                                  ? colors.edgeSoft
                                  : ratio > 0.6
                                  ? colors.chart
                                  : colors.chart.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
              ),
              child: Row(
                children: months.map((m) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        _shortMonth(m.month),
                        style: typo.caption.copyWith(
                          color: m.isAvailable ? colors.muted : colors.faint,
                          fontSize: 9.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Divider(color: colors.edgeSoft, height: 1),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: 6,
            ),
            child: Column(
              children: months.map((month) {
                return _MonthRow(
                  month: month,
                  maxSeconds: maxSeconds,
                  onTap:
                      onMonthTap != null &&
                          month.isAvailable &&
                          month.hasActivity
                      ? () => onMonthTap!(month)
                      : null,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// Label sumbu-x: tiga huruf pertama nama bulan.
  ///
  /// Sebelumnya hanya huruf pertama, sehingga Jan/Jul/Jun sama-sama tampil
  /// "J" dan grafiknya tidak bisa dibaca. Tiga huruf cukup untuk membedakan
  /// dan tetap muat di 12 kolom.
  static String _shortMonth(String name) {
    final n = name.trim();
    if (n.isEmpty) return '';
    return n.substring(0, n.length < 3 ? n.length : 3);
  }
}

class _MonthRow extends StatelessWidget {
  final YearlyMonthBucket month;
  final int maxSeconds;
  final VoidCallback? onTap;

  const _MonthRow({required this.month, required this.maxSeconds, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typo = context.typography;
    final isAvailable = month.isAvailable;
    final hasActivity = month.hasActivity;
    final ratio = maxSeconds == 0 || !isAvailable
        ? 0.0
        : ((month.totalDuration?.seconds ?? 0) / maxSeconds).clamp(0.0, 1.0);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: hasActivity ? colors.accent : colors.edge,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  month.month,
                  style: typo.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isAvailable ? colors.ink : colors.muted,
                    fontSize: 13.0,
                  ),
                ),
                const Spacer(),
                if (isAvailable) ...[
                  Text(
                    '${month.durationHours} ${l10n.analyticsUnitHours}',
                    style: typo.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 13.0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.analyticsPagesValue(month.totalPagesRead ?? 0),
                    style: typo.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 52,
                    child: Text(
                      l10n.analyticsDaysValue(month.activeDays ?? 0),
                      textAlign: TextAlign.right,
                      style: typo.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: colors.faint,
                    ),
                  ],
                ] else
                  Text('-', style: typo.caption.copyWith(color: colors.faint)),
              ],
            ),
            if (isAvailable) ...[
              const SizedBox(height: 7),
              if (!hasActivity)
                Container(
                  height: 4.0,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                )
              else
                QfProgressBar(value: ratio == 0 ? 0.04 : ratio, height: 4.0),
            ],
          ],
        ),
      ),
    );
  }
}
