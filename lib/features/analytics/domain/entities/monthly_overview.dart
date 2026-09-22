import 'package:equatable/equatable.dart';

class MonthlyOverview extends Equatable {
  final String month;
  final int year;
  final String monthLabel;
  final int totalDurationSeconds;
  final int totalPagesRead;
  final int totalVersesRead;
  final double juzEstimate;
  final int completionPercentage;
  final List<MonthlyWeekBreakdownItem> weeksBreakdown;
  final List<MonthlyCalendarDayItem> calendar;

  const MonthlyOverview({
    required this.month,
    required this.year,
    required this.monthLabel,
    required this.totalDurationSeconds,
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
    totalDurationSeconds,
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
  final int pagesRead;
  final int durationMinutes;
  final int activeDays;

  const MonthlyWeekBreakdownItem({
    required this.weekNumber,
    required this.label,
    required this.pagesRead,
    required this.durationMinutes,
    required this.activeDays,
  });

  @override
  List<Object?> get props => [
    weekNumber,
    label,
    pagesRead,
    durationMinutes,
    activeDays,
  ];
}

class MonthlyCalendarDayItem extends Equatable {
  final DateTime date;
  final int dayNumber;
  final String status; // 'completed', 'missed', 'today', 'upcoming'
  final int durationMinutes;
  final int pagesRead;

  const MonthlyCalendarDayItem({
    required this.date,
    required this.dayNumber,
    required this.status,
    required this.durationMinutes,
    required this.pagesRead,
  });

  @override
  List<Object?> get props => [
    date,
    dayNumber,
    status,
    durationMinutes,
    pagesRead,
  ];
}
