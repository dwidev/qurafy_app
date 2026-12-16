import 'entities/haid_period.dart';

/// Klasifikasi peran sebuah tanggal di dalam kalender siklus haid.
enum HaidDayKind { loggedPeriod, activePeriod, predictedPeriod, normal }

/// Satu sel pada kisi kalender bulanan (Senin hingga Minggu).
class HaidCalendarCell {
  final DateTime? date;
  final HaidDayKind kind;
  final bool isToday;

  const HaidCalendarCell({
    required this.date,
    required this.kind,
    required this.isToday,
  });
}

/// Utilitas domain murni untuk memetakan tanggal kalender, fase siklus, dan
/// jarak antar-siklus dari daftar catatan [HaidPeriod].
class HaidCycleCalendar {
  HaidCycleCalendar._();

  /// Menormalkan [DateTime] ke tanggal kalender lokal pada pukul 00:00.
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Mengecek apakah dua tanggal berada pada hari kalender yang sama.
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Menentukan jenis hari untuk [day] berdasarkan riwayat, siklus aktif,
  /// dan jendela perkiraan siklus berikutnya.
  static HaidDayKind classifyDay({
    required DateTime day,
    required DateTime today,
    required List<HaidPeriod> history,
    required bool isActive,
    required DateTime? activeStart,
    required DateTime? predictedNextStart,
    required int averagePeriodDays,
  }) {
    final target = dateOnly(day);
    final todayDate = dateOnly(today);

    if (isActive && activeStart != null) {
      final start = dateOnly(activeStart);
      if (!target.isBefore(start) && !target.isAfter(todayDate)) {
        return HaidDayKind.activePeriod;
      }
    }

    for (final cycle in history) {
      final end = cycle.endedOn;
      if (end == null) continue;
      final start = dateOnly(cycle.startedOn);
      final endDate = dateOnly(end);
      if (!target.isBefore(start) && !target.isAfter(endDate)) {
        return HaidDayKind.loggedPeriod;
      }
    }

    if (!isActive && predictedNextStart != null && averagePeriodDays > 0) {
      final start = dateOnly(predictedNextStart);
      final end = start.add(Duration(days: averagePeriodDays - 1));
      if (!target.isBefore(start) && !target.isAfter(end)) {
        return HaidDayKind.predictedPeriod;
      }
    }

    return HaidDayKind.normal;
  }

  /// Menyusun daftar sel kalender Senin-Minggu untuk bulan [year]/[month],
  /// dilengkapi sel kosong pada awal dan akhir agar membentuk baris kelipatan 7.
  static List<HaidCalendarCell> buildMonthGrid({
    required int year,
    required int month,
    required DateTime today,
    required List<HaidPeriod> history,
    required bool isActive,
    required DateTime? activeStart,
    required DateTime? predictedNextStart,
    required int averagePeriodDays,
  }) {
    final firstOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - DateTime.monday;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final todayDate = dateOnly(today);

    final cells = <HaidCalendarCell>[];
    for (var i = 0; i < totalCells; i++) {
      final dayNumber = i - leadingBlanks + 1;
      if (dayNumber < 1 || dayNumber > daysInMonth) {
        cells.add(
          const HaidCalendarCell(
            date: null,
            kind: HaidDayKind.normal,
            isToday: false,
          ),
        );
        continue;
      }

      final date = DateTime(year, month, dayNumber);
      final kind = classifyDay(
        day: date,
        today: todayDate,
        history: history,
        isActive: isActive,
        activeStart: activeStart,
        predictedNextStart: predictedNextStart,
        averagePeriodDays: averagePeriodDays,
      );
      cells.add(
        HaidCalendarCell(
          date: date,
          kind: kind,
          isToday: isSameDay(date, todayDate),
        ),
      );
    }
    return cells;
  }

  /// Menghitung jarak hari dari awal siklus sebelumnya untuk tiap entri pada
  /// [history] yang terurut kronologis (lama ke baru). Entri paling awal
  /// mengembalikan `null`.
  static List<int?> cycleIntervals(List<HaidPeriod> history) {
    if (history.isEmpty) return const [];
    final intervals = <int?>[null];
    for (var i = 1; i < history.length; i++) {
      final prev = dateOnly(history[i - 1].startedOn);
      final curr = dateOnly(history[i].startedOn);
      final diff = curr.difference(prev).inDays;
      intervals.add(diff > 0 ? diff : null);
    }
    return intervals;
  }

  /// Menggeser bulan [current] sebanyak [deltaMonths] ke tanggal 1 bulan target.
  static DateTime shiftMonth(DateTime current, int deltaMonths) =>
      DateTime(current.year, current.month + deltaMonths, 1);
}
