import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import 'journey_dummy_data.dart';

/// Header nama hari (Senin - Minggu) — clean, minimalis, dan elegan.
class JourneyDayHeader extends StatelessWidget {
  const JourneyDayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    const daysOfWeek = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];

    return Container(
      color: colors.paper,
      padding: const EdgeInsets.symmetric(vertical: 9.0),
      child: Row(
        children: daysOfWeek.asMap().entries.map((entry) {
          final index = entry.key;
          final day = entry.value;
          final isFriday = index == 4;
          final isWeekend = index >= 5;

          final Color textColor;
          if (isFriday) {
            textColor = colors.accent;
          } else if (isWeekend) {
            textColor = colors.faint;
          } else {
            textColor = colors.muted;
          }

          return Expanded(
            child: Center(
              child: Text(
                day,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  fontWeight: isFriday ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: 0.5,
                  color: textColor,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Baris legenda kartu di dasar layar kalender.
class JourneyLegendFooter extends StatelessWidget {
  const JourneyLegendFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(
          top: BorderSide(
            color: colors.edgeSoft.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildPill(
            bg: colors.accentSoft,
            border: colors.accent.withValues(alpha: 0.25),
            label: 'Khatam Mandiri',
            textColor: colors.accentDeep,
            typography: typography,
          ),
          const SizedBox(width: 10.0),
          _buildPill(
            bg: colors.edgeSoft,
            border: colors.edge,
            label: 'Bareng',
            textColor: colors.ink,
            typography: typography,
          ),
          const SizedBox(width: 10.0),
          _buildPill(
            bg: colors.paper,
            border: colors.edgeSoft,
            label: 'Habit',
            textColor: colors.body,
            typography: typography,
          ),
        ],
      ),
    );
  }

  Widget _buildPill({
    required Color bg,
    required Color border,
    required String label,
    required Color textColor,
    required dynamic typography,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
        border: Border.all(color: border, width: 0.6),
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          fontSize: 10.0,
          fontWeight: FontWeight.w600,
          color: textColor,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Grid minggu-minggu untuk satu bulan tertentu (di-swipe dalam PageView).
class JourneyWeeksGrid extends StatelessWidget {
  final List<List<CalendarDayData>> weeks;
  final ValueChanged<DateTime> onDayTapped;

  const JourneyWeeksGrid({
    super.key,
    required this.weeks,
    required this.onDayTapped,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      color: colors.surface,
      child: Column(
        children: weeks.asMap().entries.map((entry) {
          final week = entry.value;

          return Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colors.edgeSoft.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: week.asMap().entries.map((dayEntry) {
                  final dayIndex = dayEntry.key;
                  final day = dayEntry.value;
                  final isLastDay = dayIndex == week.length - 1;

                  return Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: isLastDay
                              ? BorderSide.none
                              : BorderSide(
                                  color: colors.edgeSoft.withValues(alpha: 0.5),
                                  width: 0.5,
                                ),
                        ),
                      ),
                      child: _CleanArchitecturalDayCell(
                        day: day,
                        onTap: !day.isCurrentMonth
                            ? null
                            : () => onDayTapped(day.date),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Sel hari yang menampilkan event-event sebagai kartu mini berbeda warna.
class _CleanArchitecturalDayCell extends StatelessWidget {
  final CalendarDayData day;
  final VoidCallback? onTap;

  const _CleanArchitecturalDayCell({required this.day, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Tanggal di luar bulan berjalan tampil tenang & redup
    if (!day.isCurrentMonth) {
      return Container(
        color: colors.paper.withValues(alpha: 0.5),
        padding: const EdgeInsets.all(5.0),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            '${day.dayNumber}',
            style: typography.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: colors.faint.withValues(alpha: 0.4),
              height: 1.0,
            ),
          ),
        ),
      );
    }

    final isToday = day.state == CalendarDayState.today;
    final isCompleted = day.state == CalendarDayState.completed;
    final schedules = JourneyDummyData.schedulesFor(day.dayNumber);

    return Material(
      color: colors.surface,
      child: InkWell(
        onTap: onTap,
        splashColor: colors.accentSoft.withValues(alpha: 0.25),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3.0, vertical: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nomor tanggal
              if (isToday)
                Container(
                  width: 21.0,
                  height: 21.0,
                  decoration: BoxDecoration(
                    color: colors.accent,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${day.dayNumber}',
                    style: typography.caption.copyWith(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: colors.onAccent,
                      height: 1.0,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(left: 2.0, top: 1.0),
                  child: Text(
                    '${day.dayNumber}',
                    style: typography.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: isCompleted
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isCompleted ? colors.accentDeep : colors.ink,
                      height: 1.0,
                    ),
                  ),
                ),
              const SizedBox(height: 3.0),
              // Daftar kartu mini jadwal dengan warna berbeda
              Expanded(
                child: schedules.isEmpty
                    ? const SizedBox.shrink()
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          // Menentukan berapa kartu yang muat secara elegan
                          final maxCards = constraints.maxHeight < 62 ? 1 : 2;
                          final visibleCards = schedules
                              .take(maxCards)
                              .toList();
                          final remaining =
                              schedules.length - visibleCards.length;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ...visibleCards.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 2.0),
                                  child: _buildEventCard(context, item),
                                ),
                              ),
                              if (remaining > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3.0,
                                    vertical: 1.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.edgeSoft.withValues(
                                      alpha: 0.6,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      QurafySpacing.radiusSm,
                                    ),
                                  ),
                                  child: Text(
                                    '+$remaining lagi',
                                    textAlign: TextAlign.center,
                                    style: typography.caption.copyWith(
                                      fontSize: 8.0,
                                      fontWeight: FontWeight.w600,
                                      color: colors.muted,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Membuat kartu mini sesuai kategori event
  Widget _buildEventCard(BuildContext context, JourneyDayScheduleItem item) {
    final colors = context.colors;
    final typography = context.typography;

    final (Color bg, Color border, Color textColor) = switch (item.type) {
      JourneyScheduleType.personal => (
        colors.accentSoft,
        colors.accent.withValues(alpha: 0.25),
        colors.accentDeep,
      ),
      JourneyScheduleType.group => (colors.edgeSoft, colors.edge, colors.ink),
      JourneyScheduleType.habit => (colors.paper, colors.edgeSoft, colors.body),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 3.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
        border: Border.all(color: border, width: 0.5),
      ),
      child: Text(
        item.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: typography.caption.copyWith(
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          color: textColor,
          height: 1.1,
        ),
      ),
    );
  }
}
