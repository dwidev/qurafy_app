import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/weekly_recap.dart';

class WeeklyRecapBanner extends StatelessWidget {
  final WeeklyRecap recap;
  final VoidCallback onDismiss;
  final VoidCallback onTapDetail;

  const WeeklyRecapBanner({
    super.key,
    required this.recap,
    required this.onDismiss,
    required this.onTapDetail,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTapDetail,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.edgeSoft, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recap.weekLabel,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                          fontSize: 14.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (recap.planName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          recap.planName!,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(LucideIcons.x, color: colors.faint, size: 16.0),
                  onPressed: onDismiss,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Sembunyikan',
                ),
              ],
            ),
            if (recap.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Belum ada catatan pekan lalu',
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Mulai baca hari ini untuk isi rekap minggu depan.',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.0,
                  height: 1.4,
                ),
              ),
            ] else ...[
              if (recap.weekSurahRangeLabel.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        recap.weekSurahRangeLabel,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.0,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (recap.weekSurahRangeLabelAr.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        recap.weekSurahRangeLabelAr,
                        textDirection: TextDirection.rtl,
                        style: typography.arabic.copyWith(
                          color: colors.faint,
                          fontSize: 18.0,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 10),
              _DailyStrip(days: recap.dailyBreakdown),
              const SizedBox(height: 10),
              Divider(
                height: 1,
                thickness: 1,
                color: colors.edgeSoft.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${recap.totalDurationMinutes} menit \u00b7 ${recap.totalPagesRead} halaman',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                    ),
                  ),
                  if (recap.reflectionsCount > 0) ...[
                    Text(
                      ' \u00b7 ',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.0,
                      ),
                    ),
                    Text(
                      '${recap.reflectionsCount} catatan',
                      style: typography.caption.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.0,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DailyStrip extends StatelessWidget {
  final List<WeeklyDayBreakdown> days;

  const _DailyStrip({required this.days});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: days.map((day) {
        final Color bgColor = switch (day.status) {
          WeeklyDayStatus.completed => colors.accentSoft,
          WeeklyDayStatus.paused => colors.edgeSoft,
          WeeklyDayStatus.missed => colors.edge,
          WeeklyDayStatus.today => colors.surface,
          WeeklyDayStatus.upcoming => colors.edgeSoft.withValues(alpha: 0.4),
        };

        final Border? border = switch (day.status) {
          WeeklyDayStatus.today => Border.all(color: colors.ink, width: 1.2),
          WeeklyDayStatus.upcoming => Border.all(
            color: colors.edgeSoft,
            width: 1,
          ),
          _ => null,
        };

        final Widget? center = switch (day.status) {
          WeeklyDayStatus.today => Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
          ),
          _ => null,
        };

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
                border: border,
              ),
              child: center ?? const SizedBox.shrink(),
            ),
            const SizedBox(height: 3),
            Text(
              day.dayName,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 9.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
