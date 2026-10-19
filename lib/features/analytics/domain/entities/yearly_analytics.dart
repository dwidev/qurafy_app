import 'package:equatable/equatable.dart';

import 'analytics_duration.dart';

class YearlyAnalytics extends Equatable {
  final int year;
  final YearlyTotals totals;
  final List<YearlyMonthBucket> months;

  const YearlyAnalytics({
    required this.year,
    required this.totals,
    required this.months,
  });

  @override
  List<Object?> get props => [year, totals, months];
}

class YearlyTotals extends Equatable {
  final AnalyticsDuration totalDuration;
  final int totalPagesRead;
  final int totalSessionsCount;
  final int activeDays;

  const YearlyTotals({
    required this.totalDuration,
    required this.totalPagesRead,
    required this.totalSessionsCount,
    required this.activeDays,
  });

  @override
  List<Object?> get props => [
    totalDuration,
    totalPagesRead,
    totalSessionsCount,
    activeDays,
  ];
}

class YearlyMonthBucket extends Equatable {
  final int monthNumber;
  final String month;
  final bool isAvailable;
  final AnalyticsDuration? totalDuration;
  final int? totalPagesRead;
  final int? totalSessionsCount;
  final int? activeDays;

  bool get hasActivity => (totalDuration?.seconds ?? 0) > 0;

  const YearlyMonthBucket({
    required this.monthNumber,
    required this.month,
    required this.isAvailable,
    this.totalDuration,
    this.totalPagesRead,
    this.totalSessionsCount,
    this.activeDays,
  });

  @override
  List<Object?> get props => [
    monthNumber,
    month,
    isAvailable,
    totalDuration,
    totalPagesRead,
    totalSessionsCount,
    activeDays,
  ];

  String get durationHours {
    final hours = totalDuration?.hours;
    if (hours == null) return '-';
    return hours.toStringAsFixed(1);
  }
}
