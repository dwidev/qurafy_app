import 'package:equatable/equatable.dart';

class WeeklyOverview extends Equatable {
  final String weekRange;
  final int totalDurationSeconds;
  final int totalPagesRead;
  final int dailyTargetMinutes;
  final List<WeeklyBarItem> bars;

  const WeeklyOverview({
    required this.weekRange,
    required this.totalDurationSeconds,
    required this.totalPagesRead,
    required this.dailyTargetMinutes,
    required this.bars,
  });

  @override
  List<Object?> get props => [
    weekRange,
    totalDurationSeconds,
    totalPagesRead,
    dailyTargetMinutes,
    bars,
  ];
}

class WeeklyBarItem extends Equatable {
  final String day;
  final DateTime date;
  final int durationMinutes;
  final int pagesRead;
  final bool isTargetMet;
  final bool isToday;

  const WeeklyBarItem({
    required this.day,
    required this.date,
    required this.durationMinutes,
    required this.pagesRead,
    required this.isTargetMet,
    required this.isToday,
  });

  @override
  List<Object?> get props => [
    day,
    date,
    durationMinutes,
    pagesRead,
    isTargetMet,
    isToday,
  ];
}
