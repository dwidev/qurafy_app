import 'package:equatable/equatable.dart';

import 'analytics_duration.dart';

class WeeklyOverview extends Equatable {
  final String weekRange;
  // Total durasi sudah mencakup personal + Khatam Bareng (contract §8.1).
  final AnalyticsDuration totalDuration;
  final int totalPagesRead;
  final int dailyTargetMinutes;
  final List<WeeklyBarItem> bars;

  const WeeklyOverview({
    required this.weekRange,
    required this.totalDuration,
    required this.totalPagesRead,
    required this.dailyTargetMinutes,
    required this.bars,
  });

  @override
  List<Object?> get props => [
    weekRange,
    totalDuration,
    totalPagesRead,
    dailyTargetMinutes,
    bars,
  ];
}

class WeeklyBarItem extends Equatable {
  final String day;
  final DateTime date;
  final AnalyticsDuration duration;
  final AnalyticsDuration groupDuration;
  final int pagesRead;
  final int groupPagesRead;
  final bool isTargetMet;
  final bool isToday;

  const WeeklyBarItem({
    required this.day,
    required this.date,
    required this.duration,
    this.groupDuration = AnalyticsDuration.zero,
    required this.pagesRead,
    this.groupPagesRead = 0,
    required this.isTargetMet,
    required this.isToday,
  });

  @override
  List<Object?> get props => [
    day,
    date,
    duration,
    groupDuration,
    pagesRead,
    groupPagesRead,
    isTargetMet,
    isToday,
  ];
}
