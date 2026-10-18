import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
    const daysOfWeek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return Container(
      color: colors.surface,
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

/// Baris legenda dot indikator di dasar layar kalender — clean, subtle & modern.
class JourneyLegendFooter extends StatelessWidget {
  const JourneyLegendFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            color: colors.edgeSoft.withValues(alpha: 0.6),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildLegendItem(
            color: colors.accent,
            label: 'Khatam Personal',
            colors: colors,
            typography: typography,
          ),
          const SizedBox(width: 18.0),
          _buildLegendItem(
            color: colors.ink,
            label: 'Khatam Grup',
            colors: colors,
            typography: typography,
          ),
          const SizedBox(width: 18.0),
          _buildLegendItem(
            color: colors.muted.withValues(alpha: 0.6),
            label: 'Habit',
            colors: colors,
            typography: typography,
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
class JourneyWeeksGrid extends StatelessWidget {
  final List<List<CalendarDayData>> weeks;
  final ValueChanged<DateTime> onDayTapped;
  final DateTime? selectedDate;
  final bool isDetailMode;

  const JourneyWeeksGrid({
    super.key,
    required this.weeks,
    required this.onDayTapped,
    this.selectedDate,
    this.isDetailMode = false,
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
                          right: (isLastDay || isDetailMode)
                              ? BorderSide.none
                              : BorderSide(
                                  color: colors.edgeSoft.withValues(alpha: 0.4),
                                  width: 0.5,
                                ),
                        ),
                      ),
                      child: _CleanArchitecturalDayCell(
                        day: day,
                        isSelected: isSelected,
                        isDetailMode: isDetailMode,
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

/// Sel hari yang bersih, bernapas, dan arsitektural.
/// Menampilkan nomor tanggal dan dot indikator tilawah minimalis (tanpa balok warna ramai).
class _CleanArchitecturalDayCell extends StatelessWidget {
  final CalendarDayData day;
  final bool isSelected;
  final bool isDetailMode;
  final VoidCallback? onTap;

  const _CleanArchitecturalDayCell({
    required this.day,
    this.isSelected = false,
    this.isDetailMode = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Tanggal di luar bulan berjalan tampil tenang & redup (Center horizontal)
    if (!day.isCurrentMonth) {
      if (isDetailMode) {
        return const SizedBox.shrink();
      }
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

    final isToday = day.state == CalendarDayState.today;
    final isCompleted = day.state == CalendarDayState.completed;
    final schedules = JourneyDummyData.schedulesFor(day.dayNumber);

    // MODE DETAIL: Tanggal dengan penanda bar atas saat aktif terpilih (tanpa circle tebal)
    if (isDetailMode) {
      return Material(
        color: colors.surface,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12.0),
          splashColor: colors.accentSoft.withValues(alpha: 0.25),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Penanda bar atas
                Container(
                  width: 16.0,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: isSelected ? colors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
                const SizedBox(height: 6.0),
                // Nomor tanggal bersih
                SizedBox(
                  height: 22.0,
                  child: Center(
                    child: Text(
                      '${day.dayNumber}',
                      style: typography.body.copyWith(
                        fontSize: 14.5,
                        fontWeight: (isSelected || isToday)
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? colors.accent
                            : (isToday ? colors.accentDeep : colors.ink),
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4.0),
                // Dot penanda jika ada jadwal
                Container(
                  width: 4.5,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: schedules.isNotEmpty
                        ? (isSelected
                              ? colors.accent
                              : colors.ink.withValues(alpha: 0.6))
                        : (isToday && !isSelected
                              ? colors.accent
                              : Colors.transparent),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // MODE GRID BULANAN (ARCHITECTURAL, EDITORIAL & MODERN)
    // Tampilan seimbang: terstruktur, ada info target tilawah ringkas, tanpa balok warna mencolok
    final personalItem = schedules
        .where((s) => s.type == JourneyScheduleType.personal)
        .firstOrNull;
    final groupItem = schedules
        .where((s) => s.type == JourneyScheduleType.group)
        .firstOrNull;
    final habitItem = schedules
        .where((s) => s.type == JourneyScheduleType.habit)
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
              // 1. Penanda Garis Atas saat Tanggal Terpilih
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

              // 2. Baris Nomor Tanggal (Bersih, simetris, tanpa icon ceklis)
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

              // 3. Konten Target Tilawah Ringkas & Bernilai (Bukan balok warna ramai)
              Expanded(
                child: schedules.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          // Chip Target Tilawah Personal (Latar kertas netral, aksen icon buku)
                          if (personalItem != null)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: colors.paper,
                                borderRadius: BorderRadius.circular(4.0),
                                border: Border.all(
                                  color: isCompleted
                                      ? colors.accent.withValues(alpha: 0.35)
                                      : colors.edgeSoft,
                                  width: 0.6,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.bookOpen,
                                    size: 9.0,
                                    color: colors.accent,
                                  ),
                                  const SizedBox(width: 3.0),
                                  Expanded(
                                    child: Text(
                                      personalItem.juzLabel.isNotEmpty
                                          ? personalItem.juzLabel
                                          : 'Tilawah',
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
                            ),

                          // Chip Kedua: Grup Tilawah atau Amalan Sunnah
                          if (groupItem != null) ...[
                            const SizedBox(height: 2.0),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3.0,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.edgeSoft,
                                borderRadius: BorderRadius.circular(4.0),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.users,
                                    size: 8.5,
                                    color: colors.muted,
                                  ),
                                  const SizedBox(width: 3.0),
                                  Expanded(
                                    child: Text(
                                      groupItem.juzLabel.isNotEmpty
                                          ? groupItem.juzLabel
                                          : 'Grup',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: typography.caption.copyWith(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w600,
                                        color: colors.body,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (habitItem != null &&
                              personalItem == null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: colors.paper,
                                borderRadius: BorderRadius.circular(4.0),
                                border: Border.all(
                                  color: colors.edgeSoft,
                                  width: 0.6,
                                ),
                              ),
                              child: Text(
                                habitItem.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.caption.copyWith(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w500,
                                  color: colors.muted,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),

              // 4. Baris Dot Status jika ada lebih dari 1 agenda / Sunnah tambahan
              if (schedules.length > 2 ||
                  (habitItem != null && groupItem != null))
                Padding(
                  padding: const EdgeInsets.only(top: 2.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 3.5,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: colors.faint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 2.5),
                      Container(
                        width: 3.5,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: colors.faint,
                          shape: BoxShape.circle,
                        ),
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
}
