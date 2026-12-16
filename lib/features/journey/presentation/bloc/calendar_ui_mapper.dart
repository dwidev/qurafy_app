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

  /// Status satu hari di grid, diturunkan dari seluruh schedule **dan habit**
  /// hari itu.
  ///
  /// Habit `pending` (value 0) dikirim untuk setiap tanggal (§11.1), jadi hanya
  /// habit yang benar-benar disentuh (`value > 0`) yang menentukan status.
  /// Hari tanpa schedule tapi punya habit disentuh dinilai dari habit-nya:
  /// semua `done` → `completed`, sisanya `partial` (habit tidak pernah
  /// `missed`, §11.0). Hari tanpa schedule dan tanpa habit disentuh memakai
  /// tanggal: lampau → `missed`, hari ini → `today`, depan → `upcoming`.
  /// Selebihnya diturunkan dengan prioritas:
  /// `today` > `completed` > `missed` > `upcoming` > `paused`.
  static CalendarDayState dayState(CalendarDayMark day) {
    final schedules = day.schedules;
    if (schedules.isEmpty) {
      final touchedHabits = day.habits.where((habit) => habit.value > 0);
      if (touchedHabits.isNotEmpty) {
        final allHabitsDone = touchedHabits.every((habit) => habit.isDone);
        return allHabitsDone
            ? CalendarDayState.completed
            : CalendarDayState.partial;
      }
      if (day.isToday) return CalendarDayState.today;
      final now = _dateOnly(DateTime.now());
      final d = _dateOnly(day.date);
      if (d.isBefore(now)) return CalendarDayState.missed;
      return CalendarDayState.upcoming;
    }

    final activeSchedules = schedules.where((s) => !_isExcluded(s)).toList();
    if (activeSchedules.isEmpty) return CalendarDayState.excluded;

    final allDone = activeSchedules.every(_isDone);
    if (allDone) return CalendarDayState.completed;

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

  static bool _isExcluded(CalendarDayMarkSchedule s) => s.status == 'excluded';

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
      final hasActivity =
          mark != null &&
          (mark.schedules.isNotEmpty ||
              mark.habits.any((habit) => habit.value > 0));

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

  static bool _isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Terapkan hasil `PUT /habits/:id/entries/:date` ke satu hari agenda.
  ///
  /// Semua habit lain dibiarkan apa adanya; hanya [habitId] yang diganti
  /// nilainya. Dipakai setelah server mengonfirmasi (bukan optimistis).
  static CalendarDay applyHabitEntryToDay(
    CalendarDay day, {
    required String habitId,
    required int value,
  }) {
    return day.copyWith(
      habits: [
        for (final habit in day.habits)
          if (habit.id == habitId) habit.applyEntryValue(value) else habit,
      ],
    );
  }

  /// Terapkan hasil entry ke grid bulanan, tanpa menunggu fetch ulang.
  static CalendarMonth applyHabitEntryToMonth(
    CalendarMonth month, {
    required DateTime date,
    required String habitId,
    required int value,
  }) {
    return month.copyWith(
      days: [
        for (final day in month.days)
          if (_isSameDate(day.date, date))
            day.copyWith(
              habits: [
                for (final habit in day.habits)
                  if (habit.id == habitId)
                    habit.applyEntryValue(value)
                  else
                    habit,
              ],
            )
          else
            day,
      ],
    );
  }

  /// Sinkronkan penanda strip mingguan dengan agenda hari yang sudah diubah.
  ///
  /// `hasContent` dihitung ulang dari jadwal + habit yang punya entry. System
  /// non-habit dipertahankan karena strip mingguan tidak membawa daftar jadwal
  /// lengkap untuk dihitung ulang.
  static CalendarWeek applyDayToWeek(CalendarWeek week, CalendarDay day) {
    final hasHabit = day.habits.any((habit) => habit.value > 0);

    return week.copyWith(
      days: [
        for (final weekDay in week.days)
          if (_isSameDate(weekDay.date, day.date))
            weekDay.copyWith(
              hasContent: day.schedules.isNotEmpty || hasHabit,
              systems: [
                for (final system in weekDay.systems)
                  if (system != CalendarSystem.habit) system,
                if (hasHabit) CalendarSystem.habit,
              ],
            )
          else
            weekDay,
      ],
    );
  }

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
