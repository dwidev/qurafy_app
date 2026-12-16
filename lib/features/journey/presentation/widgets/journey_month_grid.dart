import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/haid_palette.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import '../../domain/entities/calendar_month.dart';
import '../bloc/calendar_ui_mapper.dart';

/// Header nama hari (Senin - Minggu) — clean, minimalis, dan elegan.
class JourneyDayHeader extends StatelessWidget {
  const JourneyDayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final locale = Localizations.localeOf(context).toString();
    final daysOfWeek = [
      for (var weekday = 1; weekday <= 7; weekday++)
        DateFormat.E(locale).format(DateTime(2024, 1, weekday)),
    ];

    return Container(
      color: colors.paper,
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: daysOfWeek.asMap().entries.map((entry) {
          final index = entry.key;
          final day = entry.value;
          final isWeekend = index >= 5;

          final textColor = isWeekend ? colors.faint : colors.muted;

          return Expanded(
            child: Center(
              child: Text(
                day,
                style: typography.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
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

/// Baris legenda dot indikator di dasar layar kalender.
class JourneyLegendFooter extends StatelessWidget {
  final bool showHaidLegend;

  const JourneyLegendFooter({super.key, this.showHaidLegend = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final haidPalette = HaidPalette.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(
          top: BorderSide(
            color: colors.edgeSoft.withValues(alpha: 0.6),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16.0,
        runSpacing: 6.0,
        children: [
          _buildLegendItem(
            color: colors.accent,
            label: context.l10n.journeyLegendPersonal,
            colors: colors,
            typography: typography,
          ),
          _buildLegendItem(
            color: colors.accentDeep,
            label: context.l10n.journeyLegendGroup,
            colors: colors,
            typography: typography,
          ),
          _buildLegendItem(
            color: colors.ink,
            label: context.l10n.journeyLegendHabit,
            colors: colors,
            typography: typography,
          ),
          if (showHaidLegend)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.droplet,
                  size: 11.0,
                  color: haidPalette.periodAccent,
                ),
                const SizedBox(width: 5.0),
                Text(
                  context.l10n.haidLegendPeriod,
                  style: typography.caption.copyWith(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5.0,
          height: 5.0,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6.0),
        Text(
          label,
          style: typography.caption.copyWith(
            fontSize: 11.0,
            fontWeight: FontWeight.w500,
            color: colors.muted,
          ),
        ),
      ],
    );
  }
}

/// Grid minggu-minggu untuk satu bulan tertentu (di-swipe dalam PageView).
///
/// Membaca penanda hari dari [data] (bulan domain) lewat [CalendarUiMapper],
/// bukan dari data dummy.
class JourneyWeeksGrid extends StatelessWidget {
  final DateTime month;
  final CalendarMonth? data;
  final ValueChanged<DateTime> onDayTapped;
  final DateTime? selectedDate;

  /// Tanggal haid (`yyyy-MM-dd`) dari tracker haid, untuk penanda merah di
  /// kalender jejak tilawah. Komponen visual final menyusul dari branch UI.
  final Set<String> haidDates;

  const JourneyWeeksGrid({
    super.key,
    required this.month,
    required this.data,
    required this.onDayTapped,
    this.selectedDate,
    this.haidDates = const {},
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Bila data bulan belum tiba (masih loading), tetap render grid tanggal
    // penuh; hanya penanda jadwal/chip yang kosong.
    final resolved = data ?? _emptyMonth(month);
    final weeks = CalendarUiMapper.buildWeeks(
      month,
      resolved,
      haidDates: haidDates,
    );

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
                    color: colors.edgeSoft.withValues(alpha: 0.4),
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
                  final isSelected =
                      selectedDate != null &&
                      day.isCurrentMonth &&
                      day.date.year == selectedDate!.year &&
                      day.date.month == selectedDate!.month &&
                      day.date.day == selectedDate!.day;

                  return Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: isLastDay
                              ? BorderSide.none
                              : BorderSide(
                                  color: colors.edgeSoft.withValues(alpha: 0.4),
                                  width: 0.5,
                                ),
                        ),
                      ),
                      child: _CleanArchitecturalDayCell(
                        day: day,
                        mark: _markFor(day.date, resolved),
                        isSelected: isSelected,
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

  static CalendarDayMark? _markFor(DateTime date, CalendarMonth data) {
    for (final day in data.days) {
      if (day.date.year == date.year &&
          day.date.month == date.month &&
          day.date.day == date.day) {
        return day;
      }
    }
    return null;
  }

  static CalendarMonth _emptyMonth(DateTime month) {
    return CalendarMonth(
      from: DateTime(month.year, month.month),
      to: DateTime(month.year, month.month + 1, 0),
      timezone: 'Asia/Jakarta',
      days: const [],
    );
  }
}

/// Sel hari yang bersih, bernapas, dan arsitektural.
///
/// Menampilkan nomor tanggal, status (dari [CalendarUiMapper.dayState]), dan
/// chip target tilawah (personal/grup) dari penanda jadwal asli.
class _CleanArchitecturalDayCell extends StatelessWidget {
  final CalendarDayData day;
  final CalendarDayMark? mark;
  final bool isSelected;
  final VoidCallback? onTap;

  const _CleanArchitecturalDayCell({
    required this.day,
    required this.mark,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (!day.isCurrentMonth) {
      return Container(
        color: colors.paper.withValues(alpha: 0.3),
        padding: const EdgeInsets.all(5.0),
        child: Align(
          alignment: Alignment.topCenter,
          child: Text(
            '${day.dayNumber}',
            style: typography.caption.copyWith(
              fontSize: 12.0,
              fontWeight: FontWeight.w400,
              color: colors.faint.withValues(alpha: 0.35),
              height: 1.0,
            ),
          ),
        ),
      );
    }

    final schedules = mark?.schedules ?? const <CalendarDayMarkSchedule>[];
    final habits = mark?.habits ?? const <CalendarHabit>[];
    final isToday = day.state == CalendarDayState.today;
    final isCompleted = day.state == CalendarDayState.completed;
    final isHaidDay = day.state == CalendarDayState.haid;
    final haidPalette = HaidPalette.of(context);

    final personalItem = schedules
        .where((s) => s.system == CalendarSystem.personalPlan)
        .firstOrNull;
    final groupItem = schedules
        .where((s) => s.system == CalendarSystem.group)
        .firstOrNull;

    return Material(
      color: isSelected
          ? colors.accent.withValues(alpha: 0.04)
          : colors.surface,
      child: InkWell(
        onTap: onTap,
        splashColor: colors.accentSoft.withValues(alpha: 0.20),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 3.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: 14.0,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: isSelected ? colors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              ),

              const SizedBox(height: 2.0),

              Align(
                alignment: Alignment.topCenter,
                child: isToday
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(5.0),
                          border: Border.all(
                            color: colors.accent.withValues(alpha: 0.25),
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          '${day.dayNumber}',
                          style: typography.caption.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: colors.accentDeep,
                            height: 1.0,
                          ),
                        ),
                      )
                    : Text(
                        '${day.dayNumber}',
                        textAlign: TextAlign.center,
                        style: typography.caption.copyWith(
                          fontSize: 12.0,
                          fontWeight: (isSelected || isCompleted)
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? colors.accent
                              : (isCompleted ? colors.ink : colors.body),
                          height: 1.0,
                        ),
                      ),
              ),

              const SizedBox(height: 4.0),

              Expanded(
                child: isHaidDay
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          _haidChip(
                            context,
                            haidPalette: haidPalette,
                            typography: typography,
                          ),
                        ],
                      )
                    : schedules.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          if (personalItem != null)
                            _chip(
                              context,
                              icon: LucideIcons.bookOpen,
                              iconColor: colors.accent,
                              label: _chipLabel(context, personalItem),
                              highlight: isCompleted,
                              colors: colors,
                              typography: typography,
                            ),
                          if (groupItem != null) ...[
                            const SizedBox(height: 2.0),
                            _chip(
                              context,
                              icon: LucideIcons.users,
                              iconColor: colors.accentDeep,
                              label: _chipLabel(context, groupItem),
                              highlight: false,
                              colors: colors,
                              typography: typography,
                            ),
                          ],
                        ],
                      ),
              ),

              if (schedules.length > 2 || habits.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (schedules.length > 2) ...[
                        _dot(colors),
                        const SizedBox(width: 2.5),
                        _dot(colors),
                      ],
                      if (schedules.length > 2 && habits.isNotEmpty)
                        const SizedBox(width: 4.0),
                      for (final habit in habits.take(3))
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.0),
                          child: _habitDot(habit, colors),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _chipLabel(BuildContext context, CalendarDayMarkSchedule s) {
    if (s.juz != null && s.juz!.label.isNotEmpty) return s.juz!.label;
    // Hindari nama plan/grup panjang (mis. "Khatam Ramadhan") yang terpotong
    // jadi "Khata..." di sel sempit — pakai label singkat saja.
    return s.system == CalendarSystem.group
        ? context.l10n.journeyChipGroup
        : context.l10n.journeyChipKhatam;
  }

  Widget _haidChip(
    BuildContext context, {
    required HaidPalette haidPalette,
    required dynamic typography,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 3.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: haidPalette.periodSoft,
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(color: haidPalette.periodSoftBorder, width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.droplet, size: 9.0, color: haidPalette.periodAccent),
          const SizedBox(width: 3.0),
          Expanded(
            child: Text(
              context.l10n.haidLegendPeriod,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                fontSize: 9.0,
                fontWeight: FontWeight.w600,
                color: haidPalette.periodInk,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required bool highlight,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 3.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(
          color: highlight
              ? (colors.accent as Color).withValues(alpha: 0.35)
              : colors.edgeSoft,
          width: 0.6,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9.0, color: iconColor),
          const SizedBox(width: 3.0),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                fontSize: 9.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(dynamic colors) {
    return Container(
      width: 3.5,
      height: 3.5,
      decoration: BoxDecoration(color: colors.faint, shape: BoxShape.circle),
    );
  }

  /// Penanda habit di sel grid: titik penuh bila tuntas, cincin bila berjalan,
  /// cincin redup bila belum disentuh (`pending`). Maksimal tiga titik agar sel
  /// tetap lapang (`habits.take(3)`).
  Widget _habitDot(CalendarHabit habit, dynamic colors) {
    final isDone = habit.isDone;
    final isPending = habit.isPending;
    return Container(
      width: 4.0,
      height: 4.0,
      decoration: BoxDecoration(
        color: isDone ? colors.ink : Colors.transparent,
        shape: BoxShape.circle,
        border: isDone
            ? null
            : Border.all(
                color: isPending
                    ? colors.faint
                    : (colors.ink as Color).withValues(alpha: 0.45),
                width: 0.8,
              ),
      ),
    );
  }
}
