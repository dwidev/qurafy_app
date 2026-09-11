import 'package:equatable/equatable.dart';

class KhatamOverview extends Equatable {
  final int totalDays;
  final int completedDays;
  final int missedDays;
  final int remainingDays;
  final int currentDay;
  final int totalPages;
  final int readPages;
  final double progressPercentage;
  final String status;
  final int streakDays;

  const KhatamOverview({
    required this.totalDays,
    required this.completedDays,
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
    totalDays,
    completedDays,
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
