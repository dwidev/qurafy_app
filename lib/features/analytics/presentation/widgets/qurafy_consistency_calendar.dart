import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Status satu hari di kalender konsistensi (contract §8.1).
///
/// `partial` dikirim server untuk hari yang **ada tilawahnya tapi target
/// harian belum tercapai**, jadi ia sengaja dibedakan dari `missed` (tanpa
/// bacaan sama sekali).
enum CalendarDayState { completed, partial, missed, upcoming, today, paused }

class CalendarDayData {
  final int dayNumber;
  final DateTime date;
  final CalendarDayState state;
  final bool isCurrentMonth;
  final bool hasActivity;

  const CalendarDayData({
    required this.dayNumber,
    required this.date,
    required this.state,
    this.isCurrentMonth = true,
    this.hasActivity = false,
  });
}

/// Membangun grid mingguan (7 kolom) dari daftar hari berurutan — **satu
/// sumber** untuk personal & grup, supaya aturan padding tak bercabang.
///
/// - [leadingBlanks] menyisipkan sel kosong sebelum tanggal 1, sejajar dengan
///   kolom Senin (kolom kalender dimulai Senin).
/// - Sel kosong ber-`dayNumber` 0 (tanpa angka), state `upcoming`.
/// - Ekor dipad sampai kelipatan 7 agar tiap baris penuh.
List<List<CalendarDayData>> buildCalendarWeeks({
  required DateTime month,
  required List<CalendarDayData> days,
  required int leadingBlanks,
}) {
  final firstOfMonth = DateTime(month.year, month.month);

  final cells = <CalendarDayData>[];

  // Sel kosong sebelum tanggal 1.
  for (var i = 0; i < leadingBlanks; i++) {
    cells.add(
      CalendarDayData(
        dayNumber: 0,
        date: firstOfMonth.subtract(Duration(days: leadingBlanks - i)),
        state: CalendarDayState.upcoming,
        isCurrentMonth: false,
      ),
    );
  }

  cells.addAll(days);

  // Pad ekor agar tiap baris tepat 7 kolom.
  while (cells.length % 7 != 0) {
    final last = cells.last.date;
    cells.add(
      CalendarDayData(
        dayNumber: 0,
        date: last.add(const Duration(days: 1)),
        state: CalendarDayState.upcoming,
        isCurrentMonth: false,
      ),
    );
  }

  final weeks = <List<CalendarDayData>>[];
  for (var i = 0; i < cells.length; i += 7) {
    weeks.add(cells.sublist(i, i + 7));
  }
  return weeks;
}

/// Kolom kosong sebelum tanggal 1 bila kalender dimulai **Senin**.
///
/// `DateTime.weekday`: Senin = 1 … Minggu = 7. Senin → 0 kolom kosong.
int leadingBlanksForMondayStart(DateTime firstOfMonth) =>
    (firstOfMonth.weekday - DateTime.monday) % 7;

class QurafyConsistencyCalendar extends StatelessWidget {
  final String monthTitle;
  final int streakDays;
  final int targetDays;
  final List<List<CalendarDayData>> weeks;
  final ValueChanged<DateTime>? onDayTapped;

  /// Apakah legenda "Jeda" ditampilkan. Grup tak punya mode jeda, jadi legenda
  /// itu menggantung (tak pernah muncul di grid) — set `false` di sana.
  final bool showPausedLegend;

  const QurafyConsistencyCalendar({
    super.key,
    required this.monthTitle,
    required this.streakDays,
    required this.targetDays,
    required this.weeks,
    this.onDayTapped,
    this.showPausedLegend = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final daysOfWeek = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

    return QfSurfaceCard(
      radius: 16,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Judul Kalender & Badge Hari Tilawah
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  monthTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$streakDays / $targetDays Hari Tilawah',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Day of Week Header Row (S, S, R, K, J, S, M)
          Row(
            children: daysOfWeek.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Divider(color: colors.edgeSoft, height: 1),
          const SizedBox(height: 8),

          // 7-Column Calendar Grid
          Column(
            children: weeks.map((week) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3.0),
                child: Row(
                  children: week.map((day) {
                    return Expanded(
                      child: Center(
                        child: _buildInteractiveDayCell(
                          day,
                          colors,
                          typography,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Divider(color: colors.edgeSoft, height: 1),
          const SizedBox(height: 10),

          // Legend: Selesai, Hari Ini, Mendatang, Jeda
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 6,
            children: [
              _buildLegendItem(
                color: colors.accent,
                label: 'Selesai',
                isFilled: true,
                colors: colors,
                typography: typography,
              ),
              _buildLegendItem(
                color: colors.accentDeep,
                isOutline: true,
                label: 'Hari Ini',
                colors: colors,
                typography: typography,
              ),
              _buildLegendItem(
                color: colors.edge,
                label: 'Mendatang',
                colors: colors,
                typography: typography,
              ),
              if (showPausedLegend)
                _buildLegendDot(
                  color: colors.edge,
                  label: 'Jeda',
                  colors: colors,
                  typography: typography,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveDayCell(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
  ) {
    final isClickable = day.hasActivity;

    final cell = _buildDayCell(day, colors, typography);
    if (!isClickable) return cell;

    return InkWell(
      onTap: () => onDayTapped?.call(day.date),
      borderRadius: BorderRadius.circular(17),
      child: cell,
    );
  }

  Widget _buildDayCell(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
  ) {
    const size = 34.0;

    switch (day.state) {
      case CalendarDayState.completed:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      // Ada bacaan, target harian belum tercapai. Dibedakan dari `completed`
      // lewat cincin tipis (bukan lingkaran penuh), supaya hari yang "hampir"
      // tidak terbaca sama seperti hari gagal.
      case CalendarDayState.partial:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: colors.accentSoft.withValues(alpha: 0.55),
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.accent.withValues(alpha: 0.55),
              width: 1.0,
            ),
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.today:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: day.hasActivity ? colors.accentSoft : colors.surface,
            shape: BoxShape.circle,
            // Hijau pekat (bukan hitam) — seragam dengan batang "grup" pada
            // grafik aktivitas, menandai hari berjalan sebagai kehadiran,
            // bukan garis netral.
            border: Border.all(color: colors.accentDeep, width: 1.5),
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.accentDeep,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.missed:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.upcoming:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: day.isCurrentMonth
                    ? colors.muted
                    : colors.faint.withValues(alpha: 0.35),
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.paused:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.edge,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
    }
  }

  Widget _buildLegendDot({
    required Color color,
    required String label,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    bool isOutline = false,
    bool isFilled = false,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: isOutline
                ? Colors.transparent
                : isFilled
                ? colors.accentSoft
                : color,
            borderRadius: BorderRadius.circular(2),
            border: isOutline ? Border.all(color: color, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }
}
