import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/haid_palette.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

enum QfHeatmapDayStatus { completed, missed, upcoming, paused, excluded, haid }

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

/// Widget ritme konsistensi tilawah bergaya stamp card minimalis.
///
/// Bersih, bernapas (tanpa divider kaku), ramah, dan memicu rasa puas
/// membaca harian lewat lingkaran dot halus yang interaktif.
///
/// Bila [rangeStart] dan [rangeEnd] diisi, widget beralih ke **mode bulan**:
/// satu bulan per halaman, bisa di-swipe, dan swipe dibatasi pada bulan
/// pertama rentang sampai bulan terakhir rentang. Tanpa keduanya, perilaku
/// lama dipertahankan (satu grid berisi [days] apa adanya).
class QfConsistencyHeatmap extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<QfHeatmapDay> days;
  final double dotSize;
  final double spacing;
  final int? streakDays;
  final ValueChanged<QfHeatmapDay>? onDayTap;

  /// Batas kiri swipe (biasanya `plan.startDate`). Wajib diisi bersama
  /// [rangeEnd] untuk mengaktifkan mode bulan.
  final DateTime? rangeStart;

  /// Batas kanan swipe (biasanya `plan.targetDate`).
  final DateTime? rangeEnd;

  /// Bulan yang dibuka pertama kali. Default-nya bulan dari [rangeStart].
  final DateTime? initialMonth;

  const QfConsistencyHeatmap({
    super.key,
    required this.title,
    this.subtitle,
    required this.days,
    this.dotSize = 22.0,
    this.spacing = 8.0,
    this.streakDays,
    this.onDayTap,
    this.rangeStart,
    this.rangeEnd,
    this.initialMonth,
  });

  /// Mode bulan aktif bila kedua batas rentang tersedia dan masuk akal.
  bool get hasMonthRange {
    final start = rangeStart;
    final end = rangeEnd;
    if (start == null || end == null) return false;
    return !_monthOf(start).isAfter(_monthOf(end));
  }

  /// Normalisasi ke hari pertama bulan tersebut, sebagai penanda bulan.
  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  @override
  State<QfConsistencyHeatmap> createState() => _QfConsistencyHeatmapState();
}

class _QfConsistencyHeatmapState extends State<QfConsistencyHeatmap> {
  QfHeatmapDay? _selectedDay;
  PageController? _pageController;

  /// Halaman yang sedang tampil di mode bulan.
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    if (widget.hasMonthRange) {
      _currentPage = _initialPageIndex();
      _pageController = PageController(initialPage: _currentPage);
    }
  }

  @override
  void didUpdateWidget(covariant QfConsistencyHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final rangeChanged =
        oldWidget.rangeStart != widget.rangeStart ||
        oldWidget.rangeEnd != widget.rangeEnd;
    if (rangeChanged) {
      _pageController?.dispose();
      _pageController = null;
      _currentPage = widget.hasMonthRange ? _initialPageIndex() : 0;
      if (widget.hasMonthRange) {
        _pageController = PageController(initialPage: _currentPage);
      }
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  /// Semua bulan dalam rentang, urut naik. Setiap elemen menunjuk hari
  /// pertama bulannya.
  List<DateTime> get _months {
    final start = widget.rangeStart;
    final end = widget.rangeEnd;
    if (start == null || end == null) return const [];

    final first = QfConsistencyHeatmap._monthOf(start);
    final last = QfConsistencyHeatmap._monthOf(end);
    if (first.isAfter(last)) return const [];

    final months = <DateTime>[];
    var cursor = first;
    // Batas aman: rentang plan realistis jauh di bawah 600 bulan.
    while (!cursor.isAfter(last) && months.length < 600) {
      months.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return months;
  }

  /// Indeks halaman awal: bulan `initialMonth`, dijepit ke dalam rentang.
  int _initialPageIndex() {
    final months = _months;
    if (months.isEmpty) return 0;

    final target = QfConsistencyHeatmap._monthOf(
      widget.initialMonth ?? widget.rangeStart ?? months.first,
    );
    final index = months.indexWhere(
      (m) => m.year == target.year && m.month == target.month,
    );
    if (index >= 0) return index;
    // Di luar rentang: bulan sebelum rentang → halaman pertama, sesudahnya →
    // halaman terakhir.
    return target.isBefore(months.first) ? 0 : months.length - 1;
  }

  List<String> _monthNames(BuildContext context) {
    final l10n = context.l10n;
    return [
      l10n.coreMonthShortJan,
      l10n.coreMonthShortFeb,
      l10n.coreMonthShortMar,
      l10n.coreMonthShortApr,
      l10n.coreMonthShortMay,
      l10n.coreMonthShortJun,
      l10n.coreMonthShortJul,
      l10n.coreMonthShortAug,
      l10n.coreMonthShortSep,
      l10n.coreMonthShortOct,
      l10n.coreMonthShortNov,
      l10n.coreMonthShortDec,
    ];
  }

  List<String> _weekdayLabels(BuildContext context) {
    final l10n = context.l10n;
    return [
      l10n.coreWeekdayInitialSun,
      l10n.coreWeekdayInitialMon,
      l10n.coreWeekdayInitialTue,
      l10n.coreWeekdayInitialWed,
      l10n.coreWeekdayInitialThu,
      l10n.coreWeekdayInitialFri,
      l10n.coreWeekdayInitialSat,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isDark = context.theme.brightness == Brightness.dark;

    final completedCount = widget.days
        .where((d) => d.status == QfHeatmapDayStatus.completed)
        .length;
    final missedCount = widget.days
        .where((d) => d.status == QfHeatmapDayStatus.missed)
        .length;
    final haidCount = widget.days
        .where(
          (d) =>
              d.status == QfHeatmapDayStatus.haid ||
              d.status == QfHeatmapDayStatus.excluded,
        )
        .length;
    final totalDays = widget.days.length;
    final pct = totalDays > 0 ? (completedCount / totalDays * 100).toInt() : 0;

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
          // Header: judul + subtitle di kiri, cap-cap di kanan.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                          l10n.coreHeatmapCompletedSummary(
                            completedCount,
                            totalDays,
                          ),
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              // Kanan header, satu baris mendatar: badge bulan lalu streak.
              // Bulan adalah konteks halaman, streak adalah cap pencapaian —
              // keduanya muat berdampingan tanpa saling menimpa.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.hasMonthRange) ...[
                    _buildMonthBadge(colors: colors, typography: typography),
                    if (widget.streakDays != null && widget.streakDays! > 0)
                      const SizedBox(width: 6.0),
                  ],
                  if (widget.streakDays != null && widget.streakDays! > 0)
                    _buildStreakBadge(
                      colors: colors,
                      typography: typography,
                      streak: widget.streakDays!,
                    )
                  else if (!widget.hasMonthRange && totalDays > 0)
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
                        l10n.coreHeatmapCompletedPercent(pct),
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontWeight: FontWeight.w600,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12.0),

          // Label hari dalam seminggu (M S S R K J S)
          Row(
            children: _weekdayLabels(context).map((weekday) {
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

          // Grid dot 7-kolom berjarak lapang tanpa divider.
          //
          // Mode bulan: satu halaman per bulan dalam rentang plan, bisa
          // di-swipe; di luar rentang tidak bisa digeser lagi.
          if (widget.hasMonthRange)
            _buildMonthPager(colors: colors, typography: typography)
          else
            _buildWeeksGrid(
              _buildCalendarGrid(widget.days),
              colors,
              typography,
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
                    haidCount: haidCount,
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
    final haidPalette = HaidPalette.of(context);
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

      case QfHeatmapDayStatus.excluded:
      case QfHeatmapDayStatus.haid:
        bgColor = haidPalette.periodSoft;
        border = Border.all(
          color: day.isToday
              ? haidPalette.periodFill
              : haidPalette.periodSoftBorder,
          width: day.isToday ? 1.5 : 1.0,
        );
        if (isSelected) {
          boxShadow = [
            BoxShadow(
              color: haidPalette.periodAccent.withValues(alpha: 0.35),
              blurRadius: 5.0,
              spreadRadius: 1.0,
            ),
          ];
        }
        inner = Icon(
          LucideIcons.droplet,
          size: 11.0,
          color: haidPalette.periodAccent,
        );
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
          // Hari mendatang: titik penuh berwarna netral, seperti bentuk awal.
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

    final l10n = context.l10n;
    final haidPalette = HaidPalette.of(context);
    final isHaidDay =
        day.status == QfHeatmapDayStatus.haid ||
        day.status == QfHeatmapDayStatus.excluded;
    final monthNames = _monthNames(context);
    final dateStr = day.date != null
        ? '${day.date!.day} ${monthNames[day.date!.month - 1]}'
        : null;
    final dayLabel = day.dayNumber != null
        ? l10n.coreHeatmapDayNumber(day.dayNumber!)
        : (day.label ?? (day.isToday ? l10n.coreTodayLabel : ''));

    final prefix = [if (dayLabel.isNotEmpty) dayLabel, ?dateStr].join(' • ');

    switch (day.status) {
      case QfHeatmapDayStatus.completed:
        statusText = l10n.coreHeatmapStatusCompleted;
        statusColor = colors.accent;
        break;
      case QfHeatmapDayStatus.missed:
        statusText = l10n.coreHeatmapStatusMissed;
        statusColor = colors.muted;
        break;
      case QfHeatmapDayStatus.paused:
        statusText = l10n.coreHeatmapStatusPaused;
        statusColor = colors.muted;
        break;
      case QfHeatmapDayStatus.excluded:
      case QfHeatmapDayStatus.haid:
        statusText = l10n.coreHeatmapStatusHaid;
        statusColor = haidPalette.periodInk;
        break;
      case QfHeatmapDayStatus.upcoming:
        statusText = day.isToday
            ? l10n.coreHeatmapStatusTodaySchedule
            : l10n.coreHeatmapStatusUpcoming;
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
            if (isHaidDay) ...[
              Icon(
                LucideIcons.droplet,
                size: 11.0,
                color: haidPalette.periodAccent,
              ),
              const SizedBox(width: 4.0),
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
    required int haidCount,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final isDark = context.theme.brightness == Brightness.dark;
    final haidPalette = HaidPalette.of(context);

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
              context.l10n.coreHeatmapLegendCompleted(completedCount),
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
              missedCount > 0
                  ? context.l10n.coreHeatmapLegendMissed(missedCount)
                  : context.l10n.coreHeatmapStatusMissed,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),

        if (haidCount > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.droplet,
                size: 10.0,
                color: haidPalette.periodAccent,
              ),
              const SizedBox(width: 4.0),
              Text(
                context.l10n.coreHeatmapLegendHaid(haidCount),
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
              context.l10n.coreTodayLabel,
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
              context.l10n.coreHeatmapStatusUpcoming,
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

  /// Menyusun daftar hari ke dalam baris-baris 7 kolom (Minggu–Sabtu).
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

    final leadingBlanks = firstWithDate!.date!.weekday % 7;
    for (var i = 0; i < leadingBlanks; i++) {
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

  Widget _buildWeeksGrid(
    List<List<QfHeatmapDay?>> weeks,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Column(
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
    );
  }

  /// Pager bulanan: satu bulan per halaman, geser dibatasi oleh rentang plan.
  Widget _buildMonthPager({
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final months = _months;
    if (months.isEmpty || _pageController == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      // Tinggi tetap: jumlah baris tiap bulan berbeda (4–6 minggu), tanpa
      // tinggi tetap PageView akan melompat saat swipe.
      height: _monthGridHeight,
      child: PageView.builder(
        controller: _pageController,
        itemCount: months.length,
        onPageChanged: (index) {
          HapticFeedback.selectionClick();
          setState(() => _currentPage = index);
        },
        itemBuilder: (context, index) {
          return _buildMonthGrid(
            month: months[index],
            colors: colors,
            typography: typography,
          );
        },
      ),
    );
  }

  /// Streak berjalan: ikon api + total hari beruntun.
  ///
  /// Totalnya berasal dari `progress.streak` di API, bukan dihitung lokal.
  Widget _buildStreakBadge({
    required QurafyColors colors,
    required QurafyTypography typography,
    required int streak,
  }) {
    const height = 22.0;

    return Container(
      height: height,
      // Padding horizontal (bukan lebar tetap) supaya pill mengikuti panjang
      // angka: 1 digit, 2 digit, dan 3 digit sama-sama muat di layar sempit.
      padding: const EdgeInsets.symmetric(horizontal: 7.0),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: colors.accent.withValues(alpha: 0.35),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.flame, size: 10.5, color: colors.accent),
          const SizedBox(width: 3.0),
          Text(
            '$streak',
            style: typography.caption.copyWith(
              color: colors.accent,
              fontWeight: FontWeight.bold,
              fontSize: 10.5,
              height: 1.0,
            ),
          ),
          const SizedBox(width: 3.0),
          Text(
            context.l10n.coreStreakDaysUnit(streak),
            style: typography.caption.copyWith(
              color: colors.accent.withValues(alpha: 0.85),
              fontWeight: FontWeight.w600,
              fontSize: 10.0,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  /// Bulan berjalan di kanan header — pengganti badge persen di mode bulan.
  Widget _buildMonthBadge({
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final months = _months;
    if (months.isEmpty) return const SizedBox.shrink();
    final month = months[_currentPage.clamp(0, months.length - 1)];
    final monthNames = _monthNames(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Text(
        '${monthNames[month.month - 1]} ${month.year}',
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.bold,
          fontSize: 10.5,
        ),
      ),
    );
  }

  /// Tinggi satu baris grid dot: dot + jarak 2 + satu baris angka (≈11).
  /// Baris harus cukup tinggi walau ada sel yang tidak berangka, agar sel
  /// berangka tidak terpotong.
  double get _monthRowHeight => widget.dotSize + widget.spacing + 11.0;

  /// Tinggi PageView: selalu 6 baris (bentuk terpanjang sebuah bulan) supaya
  /// semua halaman muat dan tinggi kartu tidak melompat saat swipe.
  double get _monthGridHeight => _monthRowHeight * 6;

  /// Grid satu bulan penuh: semua tanggal 1..akhir bulan ditampilkan.
  ///
  /// Tanggal di luar rentang `startDate`–`targetDate` tetap punya sel (agar
  /// posisi kolom tetap benar) tapi diredupkan dan tanpa dot.
  Widget _buildMonthGrid({
    required DateTime month,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // `weekday`: Senin = 1 ... Minggu = 7. Grid dimulai Minggu, jadi geser.
    final leadingBlanks = DateTime(month.year, month.month, 1).weekday % 7;

    final cells = <Widget>[];
    for (var i = 0; i < leadingBlanks; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      cells.add(
        Center(
          // Key per tanggal: menandai sel yang mewakili hari nyata, sehingga
          // pengisi kosong tidak ikut terhitung saat diperiksa.
          key: ValueKey('heatmap-cell-${_dateOnly(date).toIso8601String()}'),
          child: _buildMonthCell(
            date: date,
            colors: colors,
            typography: typography,
          ),
        ),
      );
    }
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(
        SizedBox(
          height: _monthRowHeight,
          child: Row(
            // Sel sudah berupa Center ber-key; jangan dibungkus Center lagi,
            // supaya key tanggal tetap berada di widget terluar sel.
            children: cells
                .sublist(i, i + 7)
                .map((cell) => Expanded(child: cell))
                .toList(),
          ),
        ),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  /// Sel satu tanggal: dot status di atas, angka tanggal di bawahnya.
  ///
  /// Semua tanggal ditampilkan angkanya supaya posisinya mudah dibaca tanpa
  /// menghitung kolom. Tanggal di luar rentang plan tetap berangka (diredupkan)
  /// agar baris tidak berlubang.
  Widget _buildMonthCell({
    required DateTime date,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final start = widget.rangeStart;
    final end = widget.rangeEnd;
    final inRange =
        start != null &&
        end != null &&
        !_dateOnly(date).isBefore(_dateOnly(start)) &&
        !_dateOnly(date).isAfter(_dateOnly(end));

    final day = inRange ? _dayForDate(date) : null;
    final isToday = day?.isToday ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (day != null)
          _buildDot(day: day, colors: colors, typography: typography)
        else
          // Tanpa jadwal: lubang kosong seukuran dot agar baris tetap rata.
          SizedBox(width: widget.dotSize, height: widget.dotSize),
        const SizedBox(height: 2.0),
        Text(
          '${date.day}',
          style: typography.caption.copyWith(
            height: 1.0,
            fontSize: 9.0,
            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            color: !inRange
                ? colors.faint.withValues(alpha: 0.55)
                : (isToday
                      ? colors.accent
                      : colors.muted.withValues(alpha: 0.85)),
          ),
        ),
      ],
    );
  }

  /// Peta tanggal → status, dibangun sekali per build.
  ///
  /// `consistency[]` hanya memuat hari di dalam plan, jadi tanggal lain
  /// otomatis tidak menemukan data — bukan kasus khusus.
  QfHeatmapDay? _dayForDate(DateTime date) {
    final key = _dateOnly(date);
    return _daysByDate()[key];
  }

  Map<DateTime, QfHeatmapDay>? _cachedDaysByDate;
  List<QfHeatmapDay>? _cachedDaysSource;

  Map<DateTime, QfHeatmapDay> _daysByDate() {
    final source = widget.days;
    if (identical(source, _cachedDaysSource) && _cachedDaysByDate != null) {
      return _cachedDaysByDate!;
    }

    final map = <DateTime, QfHeatmapDay>{};
    for (final day in source) {
      final date = day.date;
      if (date == null) continue;
      map[_dateOnly(date)] = day;
    }

    _cachedDaysSource = source;
    _cachedDaysByDate = map;
    return map;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
