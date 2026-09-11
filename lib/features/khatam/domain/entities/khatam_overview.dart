import 'package:equatable/equatable.dart';

import 'khatam_plan.dart';
import 'khatam_schedule.dart';

class KhatamConsistencyDay extends Equatable {
  final String date;
  final String status; // 'completed', 'missed', 'today', 'upcoming'

  const KhatamConsistencyDay({required this.date, required this.status});

  @override
  List<Object?> get props => [date, status];
}

class KhatamOverview extends Equatable {
  final KhatamPlan? plan;
  final KhatamSchedule? todaySchedule;
  final List<KhatamSchedule> schedules;
  final List<KhatamConsistencyDay> consistency;
  final int totalDays;
  final int completedDays;
  final int exactDaysDone;
  final int missedDays;
  final int remainingDays;
  final int currentDay;
  final int totalPages;
  final int readPages;
  final double progressPercentage;
  final String status;
  final int streakDays;

  const KhatamOverview({
    this.plan,
    this.todaySchedule,
    this.schedules = const [],
    this.consistency = const [],
    required this.totalDays,
    required this.completedDays,
    this.exactDaysDone = 0,
    required this.missedDays,
    required this.remainingDays,
    required this.currentDay,
    required this.totalPages,
    required this.readPages,
    required this.progressPercentage,
    required this.status,
    required this.streakDays,
  });

  @override
  List<Object?> get props => [
    plan,
    todaySchedule,
    schedules,
    consistency,
    totalDays,
    completedDays,
    exactDaysDone,
    missedDays,
    remainingDays,
    currentDay,
    totalPages,
    readPages,
    progressPercentage,
    status,
    streakDays,
  ];
}
