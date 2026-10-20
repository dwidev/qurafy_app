import '../../../analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import '../../domain/entities/calendar_month.dart';

/// Mengubah entitas kalender domain menjadi bentuk siap-tampil untuk grid dan
/// timeline, tanpa menyentuh widget.
///
/// Ini satu-satunya tempat aturan bisnis tampilan kalender dinyatakan:
/// pemetaan status schedule → status sel, dan penentuan apakah satu hari
/// "selesai". Widget grid/timeline cukup membaca hasilnya.
class CalendarUiMapper {
  CalendarUiMapper._();

  /// Status satu hari di grid, diturunkan dari seluruh schedule hari itu.
  ///
  /// Aturan (disepakati): hari "done" hanya bila **semua** schedule-nya
  /// `done`/`completed`. Selain itu status diturunkan dari prioritas:
  /// `today` > `completed` > `missed` > `upcoming` > `paused`.
  static CalendarDayState dayState(CalendarDayMark day) {
    final schedules = day.schedules;
    if (schedules.isEmpty) {
      // Hari tanpa schedule: lampau → missed, depan → upcoming, hari ini → today.
      if (day.isToday) return CalendarDayState.today;
      final now = _dateOnly(DateTime.now());
      final d = _dateOnly(day.date);
      if (d.isBefore(now)) return CalendarDayState.missed;
      return CalendarDayState.upcoming;
    }

    // "Semua done" dulu — definisi selesai di level hari.
    final allDone = schedules.every(_isDone);
    if (allDone) return CalendarDayState.completed;

    // Prioritas status selain done.
    final hasToday = schedules.any(_isToday);
    if (hasToday || day.isToday) return CalendarDayState.today;

    final hasMissed = schedules.any(_isMissed);
    if (hasMissed) return CalendarDayState.missed;

    final hasPaused = schedules.any(_isPaused);
    if (hasPaused) return CalendarDayState.paused;

    return CalendarDayState.upcoming;
  }

  static bool _isDone(CalendarDayMarkSchedule s) =>
      s.status == 'done' || s.status == 'completed';

  static bool _isToday(CalendarDayMarkSchedule s) => s.status == 'today';

  static bool _isMissed(CalendarDayMarkSchedule s) => s.status == 'missed';

  static bool _isPaused(CalendarDayMarkSchedule s) => s.status == 'paused';

  /// Membangun grid 7-kolom dari bulan domain, dengan sel transisi redup.
  static List<List<CalendarDayData>> buildWeeks(
    DateTime month,
    CalendarMonth data,
  ) {
    final firstOfMonth = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = leadingBlanksForMondayStart(firstOfMonth);

    final byDate = <String, CalendarDayMark>{};
    for (final day in data.days) {
      byDate[_dateKey(day.date)] = day;
    }

    final cells = <CalendarDayData>[];

    for (var i = 0; i < leadingBlanks; i++) {
      final prevDate = firstOfMonth.subtract(Duration(days: leadingBlanks - i));
      cells.add(
        CalendarDayData(
          dayNumber: prevDate.day,
          date: prevDate,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
      );
    }

    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(month.year, month.month, d);
      final mark = byDate[_dateKey(date)];
      final state = mark != null
          ? dayState(mark)
          : _dateOnly(date).isBefore(_dateOnly(DateTime.now()))
          ? CalendarDayState.missed
          : CalendarDayState.upcoming;
      final hasActivity = mark != null && mark.schedules.isNotEmpty;

      cells.add(
        CalendarDayData(
          dayNumber: d,
          date: date,
          state: state,
          isCurrentMonth: true,
          hasActivity: hasActivity,
        ),
      );
    }

    var nextOffset = 1;
    final lastOfMonth = DateTime(month.year, month.month, daysInMonth);
    while (cells.length % 7 != 0) {
      final nextDate = lastOfMonth.add(Duration(days: nextOffset));
      cells.add(
        CalendarDayData(
          dayNumber: nextDate.day,
          date: nextDate,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
      );
      nextOffset++;
    }

    final weeks = <List<CalendarDayData>>[];
    for (var i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, i + 7));
    }
    return weeks;
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
