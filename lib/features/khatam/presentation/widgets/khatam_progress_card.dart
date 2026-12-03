import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../utils/plan_formatters.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';

/// Card progres khatam simpel dan bernapas dengan row section metrik di dalamnya.
class KhatamProgressCard extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;
  final double progressPct;
  final int days;
  final int totalDays;
  final int daysLeft;
  final int currentStreak;

  const KhatamProgressCard({
    super.key,
    required this.plan,
    this.overview,
    required this.progressPct,
    required this.days,
    required this.totalDays,
    required this.daysLeft,
    required this.currentStreak,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final l10n = context.l10n;

    final readPages = overview?.readPages ?? 0;
    final totalPages = overview?.totalPages ?? 604;
    final targetStr = formatLocalizedShortDate(context, plan.targetDate);
    final startStr = formatLocalizedShortDate(context, plan.startDate);
    final pctInt = (progressPct * 100).toInt();
    final isUpcoming = plan.isUpcoming;

    return SizedBox(
      width: double.infinity,
      // Tanpa `shadow` khusus: kartu ini dulu menimpanya dengan bayangan
      // `alpha 0.03 / blur 4` yang praktis tak terlihat, sehingga terbaca
      // datar dibanding kartu lain di layar yang sama. Sekarang mengikuti
      // bayangan bawaan `QfSurfaceCard`.
      child: QfSurfaceCard(
        radius: 16,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Baris atas: Judul & tanggal target
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.khatamProgressTitle,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 14.0,
                  ),
                ),
                Text(
                  l10n.khatamProgressTargetDate(targetStr),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            Row(
              children: [
                Icon(
                  isUpcoming
                      ? LucideIcons.calendarClock
                      : plan.isFullKhatam
                      ? LucideIcons.bookOpen
                      : LucideIcons.arrowRightCircle,
                  size: 13.0,
                  color: colors.accent,
                ),
                const SizedBox(width: 6.0),
                Text(
                  isUpcoming
                      ? l10n.khatamProgressNotStarted(startStr)
                      : plan.isFullKhatam
                      ? l10n.khatamProgressFullKhatam
                      : l10n.khatamProgressContinued,
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10.0),

            // Baris progres utama: Hari & persentase
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  l10n.khatamProgressDayOfTotal(days, totalDays),
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '$pctInt%',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.accent,
                    fontSize: 18.0,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10.0),

            // Bilah progres gradasi hijau
            QfProgressBar(value: progressPct, height: 6.0),

            const SizedBox(height: 14.0),

            // Row section metrik di dalam kartu
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 10.0,
              ),
              decoration: BoxDecoration(
                color: colors.edgeSoft.withValues(alpha: isDark ? 0.35 : 0.50),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildMetric(
                      label: l10n.khatamRemainingDaysLabel,
                      value: l10n.khatamDaysCount(daysLeft),
                      colors: colors,
                      typography: typography,
                    ),
                  ),
                  Expanded(
                    child: _buildMetric(
                      label: l10n.khatamLabelPages,
                      value: '$readPages/$totalPages',
                      colors: colors,
                      typography: typography,
                    ),
                  ),
                  Expanded(
                    child: _buildMetric(
                      label: l10n.khatamStatStreak,
                      value: l10n.khatamDaysCount(currentStreak),
                      colors: colors,
                      typography: typography,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              l10n.khatamStatStreakHint,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric({
    required String label,
    required String value,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          value,
          style: typography.body.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 13.0,
          ),
        ),
      ],
    );
  }
}
