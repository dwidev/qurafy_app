import 'package:equatable/equatable.dart';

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
  final int totalDurationSeconds;
  final int totalPagesRead;
  final int totalSessionsCount;
  final int activeDays;

  const YearlyTotals({
    required this.totalDurationSeconds,
    required this.totalPagesRead,
    required this.totalSessionsCount,
    required this.activeDays,
  });

  @override
  List<Object?> get props => [
    totalDurationSeconds,
    totalPagesRead,
    totalSessionsCount,
    activeDays,
  ];
}

class YearlyMonthBucket extends Equatable {
  final int monthNumber;
  final String month;
  final bool isAvailable;
  final int? totalDurationSeconds;
  final int? totalPagesRead;
  final int? totalSessionsCount;
  final int? activeDays;

  bool get hasActivity => (totalDurationSeconds ?? 0) > 0;

  const YearlyMonthBucket({
    required this.monthNumber,
    required this.month,
    required this.isAvailable,
    this.totalDurationSeconds,
    this.totalPagesRead,
    this.totalSessionsCount,
    this.activeDays,
  });

  @override
  List<Object?> get props => [
    monthNumber,
    month,
    isAvailable,
    totalDurationSeconds,
    totalPagesRead,
    totalSessionsCount,
    activeDays,
  ];

  String get durationHours => totalDurationSeconds != null
      ? (totalDurationSeconds! / 3600.0).toStringAsFixed(1)
      : '-';
}
