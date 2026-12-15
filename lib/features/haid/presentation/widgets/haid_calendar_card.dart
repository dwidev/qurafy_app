import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_cycle_calendar.dart';
import '../../domain/haid_preview_store.dart';
import 'haid_date_formatter.dart';
import 'haid_palette.dart';

/// Kalender bulanan siklus di atas `QfSurfaceCard` netral khas Qurafy dengan
/// penanda merah untuk hari haid tercatat dan aktif, lingkaran putus-putus
/// rose lembut untuk perkiraan, serta cincin hijau Qurafy untuk hari ini.
class HaidCalendarCard extends StatefulWidget {
  final HaidPreviewStore store;

  const HaidCalendarCard({super.key, required this.store});

  @override
  State<HaidCalendarCard> createState() => _HaidCalendarCardState();
}

class _HaidCalendarCardState extends State<HaidCalendarCard> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = HaidCycleCalendar.shiftMonth(_visibleMonth, delta);
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _visibleMonth = DateTime(now.year, now.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayAccent = isDark ? colors.accent : colors.accentDeep;
    final now = DateTime.now();
    final isCurrentMonth =
        _visibleMonth.year == now.year && _visibleMonth.month == now.month;
    final weekdays = HaidDateFormatter.weekdaysShort(context);
    final cells = HaidCycleCalendar.buildMonthGrid(
      year: _visibleMonth.year,
      month: _visibleMonth.month,
      today: now,
      history: widget.store.history,
      isActive: widget.store.isActive,
      activeStart: widget.store.activeStart,
      predictedNextStart: widget.store.predictedNextStart,
      averagePeriodDays: widget.store.averagePeriodDays,
    );
    final rowCount = cells.length ~/ 7;

    return QfSurfaceCard(
      radius: 22.0,
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space4,
        QurafySpacing.space5,
        QurafySpacing.space5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.haidCalendarHeading,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      HaidDateFormatter.monthYear(context, _visibleMonth),
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isCurrentMonth)
                Padding(
                  padding: const EdgeInsets.only(right: QurafySpacing.space1),
                  child: TextButton(
                    onPressed: _jumpToToday,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44.0, 44.0),
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      foregroundColor: todayAccent,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.haidCalendarToday,
                      style: typography.label.copyWith(
                        color: todayAccent,
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              _MonthNavButton(
                icon: LucideIcons.chevronLeft,
                tooltip: l10n.haidCalendarPrevMonth,
                onPressed: () => _shiftMonth(-1),
              ),
              const SizedBox(width: QurafySpacing.space1),
              _MonthNavButton(
                icon: LucideIcons.chevronRight,
                tooltip: l10n.haidCalendarNextMonth,
                onPressed: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              for (final dayName in weekdays)
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.0),
                        child: Text(
                          dayName,
                          maxLines: 1,
                          softWrap: false,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          for (var row = 0; row < rowCount; row++)
            Padding(
              padding: EdgeInsets.only(
                top: row == 0 ? 0.0 : QurafySpacing.space1,
              ),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(child: _DayCellView(cell: cells[(row * 7) + col])),
                ],
              ),
            ),
          const SizedBox(height: QurafySpacing.space4),
          Divider(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space3),
          Wrap(
            spacing: QurafySpacing.space4,
            runSpacing: QurafySpacing.space2,
            children: [
              _LegendItem(
                marker: Container(
                  width: 10.0,
                  height: 10.0,
                  decoration: BoxDecoration(
                    color: palette.periodFill,
                    shape: BoxShape.circle,
                  ),
                ),
                label: l10n.haidLegendPeriod,
              ),
              _LegendItem(
                marker: Container(
                  width: 10.0,
                  height: 10.0,
                  decoration: BoxDecoration(
                    color: palette.predictedTint,
                    shape: BoxShape.circle,
                  ),
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: palette.predictedBorder,
                      strokeWidth: 1.2,
                      dashCount: 6,
                    ),
                  ),
                ),
                label: l10n.haidLegendPredicted,
              ),
              _LegendItem(
                marker: Container(
                  width: 10.0,
                  height: 10.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.accent, width: 1.6),
                  ),
                ),
                label: l10n.haidLegendToday,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _MonthNavButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 44.0, minHeight: 44.0),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 36.0,
        height: 36.0,
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16.0, color: colors.ink),
      ),
    );
  }
}

class _DayCellView extends StatelessWidget {
  final HaidCalendarCell cell;

  const _DayCellView({required this.cell});

  @override
  Widget build(BuildContext context) {
    if (cell.date == null) return const SizedBox(height: 36.0);

    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPeriod =
        cell.kind == HaidDayKind.loggedPeriod ||
        cell.kind == HaidDayKind.activePeriod;
    final isPredicted = cell.kind == HaidDayKind.predictedPeriod;

    final textColor = isPeriod
        ? palette.periodOnRed
        : isPredicted
        ? palette.periodInk
        : cell.isToday
        ? (isDark ? colors.accent : colors.accentDeep)
        : colors.ink;
    final fontWeight = isPeriod || cell.isToday
        ? FontWeight.w600
        : isPredicted
        ? FontWeight.w500
        : FontWeight.w400;

    return SizedBox(
      height: 36.0,
      child: Center(
        child: SizedBox(
          width: 34.0,
          height: 34.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isPeriod)
                Container(
                  width: 30.0,
                  height: 30.0,
                  decoration: BoxDecoration(
                    color: cell.kind == HaidDayKind.activePeriod
                        ? palette.periodFillActive
                        : palette.periodFill,
                    shape: BoxShape.circle,
                  ),
                ),
              if (isPredicted)
                Container(
                  width: 30.0,
                  height: 30.0,
                  decoration: BoxDecoration(
                    color: palette.predictedTint,
                    shape: BoxShape.circle,
                  ),
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: palette.predictedBorder,
                      strokeWidth: 1.25,
                      dashCount: 10,
                    ),
                  ),
                ),
              if (cell.isToday && !isPeriod)
                Container(
                  width: 30.0,
                  height: 30.0,
                  decoration: BoxDecoration(
                    color: isPredicted ? null : colors.accentFaint,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.accent, width: 1.6),
                  ),
                ),
              if (cell.isToday && isPeriod)
                Container(
                  width: 34.0,
                  height: 34.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.ink.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                  ),
                ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(2.0),
                  child: Text(
                    '${cell.date!.day}',
                    style: typography.caption.copyWith(
                      color: textColor,
                      fontSize: 12.5,
                      fontWeight: fontWeight,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Widget marker;
  final String label;

  const _LegendItem({required this.marker, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marker,
        const SizedBox(width: 6.0),
        Flexible(
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
        ),
      ],
    );
  }
}

/// Melukis cincin putus-putus halus untuk penanda jendela perkiraan siklus.
class _DashedCirclePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int dashCount;

  const _DashedCirclePainter({
    required this.color,
    required this.strokeWidth,
    required this.dashCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final deflated = rect.deflate(strokeWidth / 2.0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final step = (2.0 * math.pi) / dashCount;
    final dashSweep = step * 0.52;
    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(
        deflated,
        (-math.pi / 2.0) + (i * step),
        dashSweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashCount != dashCount;
  }
}
