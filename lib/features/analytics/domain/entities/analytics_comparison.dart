import 'package:equatable/equatable.dart';

class PeriodComparisonMetric extends Equatable {
  final int durationSeconds;
  final int pagesRead;
  final int sessionCount;

  const PeriodComparisonMetric({
    required this.durationSeconds,
    required this.pagesRead,
    required this.sessionCount,
  });

  @override
  List<Object?> get props => [durationSeconds, pagesRead, sessionCount];
}

class AnalyticsComparison extends Equatable {
  final PeriodComparisonMetric thisWeek;
  final PeriodComparisonMetric lastWeek;
  final PeriodComparisonMetric thisMonth;
  final PeriodComparisonMetric lastMonth;

  const AnalyticsComparison({
    required this.thisWeek,
    required this.lastWeek,
    required this.thisMonth,
    required this.lastMonth,
  });

  @override
  List<Object?> get props => [thisWeek, lastWeek, thisMonth, lastMonth];
}
