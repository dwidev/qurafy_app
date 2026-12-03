import 'package:equatable/equatable.dart';

import 'analytics_duration.dart';

class MonthlyOverview extends Equatable {
  final String month;
  final int year;
  final String monthLabel;
  final AnalyticsDuration totalDuration;
  final int totalPagesRead;
  final int totalVersesRead;
  final double juzEstimate;
  final int completionPercentage;
  final List<MonthlyWeekBreakdownItem> weeksBreakdown;
  final List<MonthlyCalendarDayItem> calendar;

  /// Jumlah hari dengan bacaan di bulan ini, dihitung dari kalender server.
  ///
  /// Bukan `completionPercentage` (persentase 604 halaman) dan bukan streak:
  /// ini hitungan hari, dipakai lencana "x / n hari tilawah" di kalender.
  int get activeDays => calendar
      .where((day) => day.duration.minutes > 0 || day.pagesRead > 0)
      .length;

  const MonthlyOverview({
    required this.month,
    required this.year,
    required this.monthLabel,
    required this.totalDuration,
    required this.totalPagesRead,
    required this.totalVersesRead,
    required this.juzEstimate,
    required this.completionPercentage,
    required this.weeksBreakdown,
    required this.calendar,
  });

  @override
  List<Object?> get props => [
    month,
    year,
    monthLabel,
    totalDuration,
    totalPagesRead,
    totalVersesRead,
    juzEstimate,
    completionPercentage,
    weeksBreakdown,
    calendar,
  ];
}

class MonthlyWeekBreakdownItem extends Equatable {
  final int weekNumber;
  final String label;
  // `pagesRead` & `duration` sudah mencakup personal + Khatam Bareng
  // (contract §8.1) — tidak ada lagi segmen group terpisah di sini.
  final int pagesRead;
  final AnalyticsDuration duration;
  final int activeDays;

  const MonthlyWeekBreakdownItem({
    required this.weekNumber,
    required this.label,
    required this.pagesRead,
    required this.duration,
    required this.activeDays,
  });

  @override
  List<Object?> get props => [
    weekNumber,
    label,
    pagesRead,
    duration,
    activeDays,
  ];
}

class MonthlyCalendarDayItem extends Equatable {
  final DateTime date;
  final int dayNumber;
  final String status; // 'completed', 'missed', 'today', 'upcoming'
  final AnalyticsDuration duration;
  final AnalyticsDuration groupDuration;
  final int pagesRead;
  final int groupPagesRead;

  const MonthlyCalendarDayItem({
    required this.date,
    required this.dayNumber,
    required this.status,
    required this.duration,
    this.groupDuration = AnalyticsDuration.zero,
    required this.pagesRead,
    this.groupPagesRead = 0,
  });

  @override
  List<Object?> get props => [
    date,
    dayNumber,
    status,
    duration,
    groupDuration,
    pagesRead,
    groupPagesRead,
  ];
}
