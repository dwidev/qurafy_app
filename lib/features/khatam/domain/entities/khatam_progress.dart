import 'package:equatable/equatable.dart';

class KhatamProgress extends Equatable {
  final int dayNumber;
  final int totalDays;
  final int percentCompleted;
  final int daysRemaining;
  final int streak;
  final int exactDaysDone;

  const KhatamProgress({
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

  KhatamProgress copyWith({
    int? dayNumber,
    int? totalDays,
    int? percentCompleted,
    int? daysRemaining,
    int? streak,
    int? exactDaysDone,
  }) {
    return KhatamProgress(
      dayNumber: dayNumber ?? this.dayNumber,
      totalDays: totalDays ?? this.totalDays,
      percentCompleted: percentCompleted ?? this.percentCompleted,
      daysRemaining: daysRemaining ?? this.daysRemaining,
      streak: streak ?? this.streak,
      exactDaysDone: exactDaysDone ?? this.exactDaysDone,
    );
  }
}
