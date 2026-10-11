import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

enum QfHeatmapDayStatus { completed, missed, upcoming, paused }

class QfHeatmapDay {
  final QfHeatmapDayStatus status;
  final bool isToday;
  final DateTime? date;
  final int? dayNumber;
  final String? label;

  const QfHeatmapDay({
    required this.status,
    required this.isToday,
    this.date,
    this.dayNumber,
    this.label,
  });
}

const List<String> _kHeatmapMonthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _kHeatmapWeekdayLabels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

/// Widget ritme konsistensi tilawah bergaya stamp card minimalis.
///
/// Bersih, bernapas (tanpa divider kaku), ramah, dan memicu rasa puas
/// membaca harian lewat lingkaran dot halus yang interaktif.
class QfConsistencyHeatmap extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<QfHeatmapDay> days;
  final double dotSize;
  final double spacing;
  final int? streakDays;
  final ValueChanged<QfHeatmapDay>? onDayTap;

  const QfConsistencyHeatmap({
    super.key,
    required this.title,
    this.subtitle,
    required this.days,
    this.dotSize = 22.0,
    this.spacing = 8.0,
    this.streakDays,
    this.onDayTap,
  });

  @override
  State<QfConsistencyHeatmap> createState() => _QfConsistencyHeatmapState();
}

class _QfConsistencyHeatmapState extends State<QfConsistencyHeatmap> {
  QfHeatmapDay? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final completedCount = widget.days
        .where((d) => d.status == QfHeatmapDayStatus.completed)
        .length;
    final missedCount = widget.days
        .where((d) => d.status == QfHeatmapDayStatus.missed)
        .length;
    final totalDays = widget.days.length;
    final pct = totalDays > 0 ? (completedCount / totalDays * 100).toInt() : 0;

    final weeks = _buildCalendarGrid(widget.days);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.0 : 0.03),
            blurRadius: 4.0,
            offset: const Offset(0.0, 1.0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Judul bersih & badge ritme
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 14.0,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      widget.subtitle ??
                          '$completedCount dari $totalDays hari tuntas',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              if (widget.streakDays != null && widget.streakDays! > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(100.0),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.20),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.flame, size: 12.0, color: colors.accent),
                      const SizedBox(width: 4.0),
                      Text(
                        '${widget.streakDays} hari streak',
                        style: typography.caption.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.0,
                        ),
                      ),
                    ],
                  ),
                )
              else if (totalDays > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Text(
                    '$pct% tuntas',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12.0),

          // Label hari dalam seminggu (S S R K J S M)
          Row(
            children: _kHeatmapWeekdayLabels.map((weekday) {
              return Expanded(
                child: Center(
                  child: Text(
                    weekday,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.0,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 8.0),

          // Grid dot 7-kolom berjarak lapang tanpa divider
          Column(
            children: weeks.map((week) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: widget.spacing / 2),
                child: Row(
                  children: week.map((day) {
                    return Expanded(
                      child: Center(
                        child: _buildDot(
                          day: day,
                          colors: colors,
                          typography: typography,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12.0),

          // Footer interaktif: status hari yang di-tap atau micro-legend bernapas
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _selectedDay != null
                ? _buildSelectedDayPill(
                    key: ValueKey(_selectedDay.hashCode),
                    day: _selectedDay!,
                    colors: colors,
                    typography: typography,
                  )
                : _buildMicroLegend(
                    completedCount: completedCount,
                    missedCount: missedCount,
                    colors: colors,
                    typography: typography,
                  ),
          ),
        ],
      ),
    );
  }

  /// Dot mungil yang ramah, bersih, dan memuaskan disentuh.
  Widget _buildDot({
    required QfHeatmapDay? day,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    if (day == null) {
      return SizedBox(width: widget.dotSize, height: widget.dotSize);
    }

    final isDark = context.theme.brightness == Brightness.dark;
    final isSelected = _selectedDay == day;
    Color? bgColor;
    Gradient? gradient;
    Border? border;
    List<BoxShadow>? boxShadow;
    Widget? inner;

    switch (day.status) {
      case QfHeatmapDayStatus.completed:
        gradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
              : const [Color(0xFF22C55E), Color(0xFF15803D)],
        );
        boxShadow = [
          BoxShadow(
            color: (isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A))
                .withValues(alpha: isDark ? 0.22 : 0.30),
            blurRadius: 4.5,
            offset: const Offset(0.0, 1.5),
          ),
          if (isSelected)
            BoxShadow(
              color: colors.accent.withValues(alpha: 0.45),
              blurRadius: 6.0,
              spreadRadius: 1.0,
            ),
        ];
        if (day.isToday) {
          border = Border.all(color: colors.surface, width: 1.5);
        }
        inner = Icon(
          LucideIcons.check,
          size: 11.5,
          color: isDark ? Colors.black : Colors.white,
        );
        break;

      case QfHeatmapDayStatus.missed:
        bgColor = colors.edgeSoft;
        inner = Container(
          width: 5.0,
          height: 1.5,
          decoration: BoxDecoration(
            color: colors.faint,
            borderRadius: BorderRadius.circular(1.0),
          ),
        );
        break;

      case QfHeatmapDayStatus.paused:
        bgColor = colors.edgeSoft;
        inner = Icon(LucideIcons.pause, size: 8.5, color: colors.faint);
        break;

      case QfHeatmapDayStatus.upcoming:
        if (day.isToday) {
          bgColor = colors.accentSoft;
          border = Border.all(color: colors.accent, width: 1.0);
          boxShadow = [
            BoxShadow(
              color: colors.accent.withValues(alpha: 0.15),
              blurRadius: 3.0,
              offset: const Offset(0.0, 1.0),
            ),
            if (isSelected)
              BoxShadow(
                color: colors.accent.withValues(alpha: 0.45),
                blurRadius: 6.0,
                spreadRadius: 1.0,
              ),
          ];
          inner = null;
        } else {
          bgColor = Colors.transparent;
          inner = Container(
            width: 5.0,
            height: 5.0,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              shape: BoxShape.circle,
            ),
          );
        }
        break;
    }

    if (isSelected && boxShadow == null) {
      boxShadow = [
        BoxShadow(
          color: colors.accent.withValues(alpha: 0.40),
          blurRadius: 5.0,
          spreadRadius: 1.0,
        ),
      ];
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          if (_selectedDay == day) {
            _selectedDay = null;
          } else {
            _selectedDay = day;
          }
        });
        widget.onDayTap?.call(day);
      },
      child: Container(
        width: widget.dotSize,
        height: widget.dotSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bgColor,
          gradient: gradient,
          shape: BoxShape.circle,
          border: border,
          boxShadow: boxShadow,
        ),
        child: inner,
      ),
    );
  }

  /// Pill interaktif saat user menekan salah satu dot.
  Widget _buildSelectedDayPill({
    Key? key,
    required QfHeatmapDay day,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    String statusText;
    Color statusColor;

    final dateStr = day.date != null
        ? '${day.date!.day} ${_kHeatmapMonthNames[day.date!.month - 1]}'
        : null;
    final dayLabel = day.dayNumber != null
        ? 'Hari ke-${day.dayNumber}'
        : (day.label ?? (day.isToday ? 'Hari ini' : ''));

    final prefix = [if (dayLabel.isNotEmpty) dayLabel, ?dateStr].join(' • ');

    switch (day.status) {
      case QfHeatmapDayStatus.completed:
        statusText = 'Tuntas ✨';
        statusColor = colors.accent;
        break;
      case QfHeatmapDayStatus.missed:
        statusText = 'Terlewat';
        statusColor = colors.muted;
        break;
      case QfHeatmapDayStatus.paused:
        statusText = 'Dijeda';
        statusColor = colors.muted;
        break;
      case QfHeatmapDayStatus.upcoming:
        statusText = day.isToday ? 'Jadwal hari ini 📖' : 'Mendatang';
        statusColor = day.isToday ? colors.accent : colors.faint;
        break;
    }

    return Center(
      child: Container(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: BorderRadius.circular(100.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (prefix.isNotEmpty) ...[
              Text(
                prefix,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                ),
              ),
              Text(
                '  ·  ',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.0,
                ),
              ),
            ],
            Text(
              statusText,
              style: typography.caption.copyWith(
                color: statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 11.0,
              ),
            ),
            const SizedBox(width: 6.0),
            GestureDetector(
              onTap: () => setState(() => _selectedDay = null),
              child: Icon(LucideIcons.x, size: 11.0, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }

  /// Micro-legend ultra-bersih satu baris.
  Widget _buildMicroLegend({
    required int completedCount,
    required int missedCount,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final isDark = context.theme.brightness == Brightness.dark;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12.0,
      runSpacing: 6.0,
      children: [
        // Selesai (gradasi + micro glow)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7.5,
              height: 7.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
                      : const [Color(0xFF22C55E), Color(0xFF15803D)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: 0.35),
                    blurRadius: 3.0,
                    offset: const Offset(0.0, 1.0),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4.0),
            Text(
              'Tuntas ($completedCount)',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),

        // Terlewat
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7.5,
              height: 7.5,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Container(
                width: 3.5,
                height: 1.0,
                decoration: BoxDecoration(
                  color: colors.faint,
                  borderRadius: BorderRadius.circular(1.0),
                ),
              ),
            ),
            const SizedBox(width: 4.0),
            Text(
              missedCount > 0 ? 'Terlewat ($missedCount)' : 'Terlewat',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),

        // Hari Ini
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7.5,
              height: 7.5,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                shape: BoxShape.circle,
                border: Border.all(color: colors.accent, width: 1.0),
              ),
            ),
            const SizedBox(width: 4.0),
            Text(
              'Hari ini',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),

        // Mendatang
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4.0),
            Text(
              'Mendatang',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Menyusun daftar hari ke dalam baris-baris 7 kolom (Senin–Minggu).
  List<List<QfHeatmapDay?>> _buildCalendarGrid(List<QfHeatmapDay> days) {
    if (days.isEmpty) return const [];

    final firstWithDate = days.cast<QfHeatmapDay?>().firstWhere(
      (d) => d?.date != null,
      orElse: () => null,
    );

    if (firstWithDate?.date == null) {
      final List<List<QfHeatmapDay?>> grid = [];
      for (var i = 0; i < days.length; i += 7) {
        final end = (i + 7 < days.length) ? i + 7 : days.length;
        final row = days.sublist(i, end).cast<QfHeatmapDay?>();
        if (row.length < 7) {
          grid.add([
            ...row,
            ...List<QfHeatmapDay?>.filled(7 - row.length, null),
          ]);
        } else {
          grid.add(row);
        }
      }
      return grid;
    }

    final List<List<QfHeatmapDay?>> grid = [];
    List<QfHeatmapDay?> currentWeek = [];

    final firstWeekday = firstWithDate!.date!.weekday;
    for (var i = 1; i < firstWeekday; i++) {
      currentWeek.add(null);
    }

    for (final day in days) {
      currentWeek.add(day);
      if (currentWeek.length == 7) {
        grid.add(currentWeek);
        currentWeek = [];
      }
    }

    if (currentWeek.isNotEmpty) {
      while (currentWeek.length < 7) {
        currentWeek.add(null);
      }
      grid.add(currentWeek);
    }

    return grid;
  }
}
