import 'package:equatable/equatable.dart';

class CompleteScheduleProgress extends Equatable {
  final int dayNumber;
  final int totalDays;
  final double percentCompleted;
  final int daysRemaining;
  final int streak;
  final int exactDaysDone;

  const CompleteScheduleProgress({
    required this.dayNumber,
    required this.totalDays,
    required this.percentCompleted,
    required this.daysRemaining,
    required this.streak,
    required this.exactDaysDone,
  });

  @override
  List<Object?> get props => [
    dayNumber,
    totalDays,
    percentCompleted,
    daysRemaining,
    streak,
    exactDaysDone,
  ];
}

class CompleteScheduleResult extends Equatable {
  final String scheduleId;
  final String status;
  final bool isPlanCompleted;
  final CompleteScheduleProgress progress;

  const CompleteScheduleResult({
    required this.scheduleId,
    required this.status,
    required this.isPlanCompleted,
    required this.progress,
  });

  @override
  List<Object?> get props => [scheduleId, status, isPlanCompleted, progress];
}
