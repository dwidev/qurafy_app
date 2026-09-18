import 'package:equatable/equatable.dart';

class AnalyticsSummary extends Equatable {
  final int totalReadingSeconds;
  final int totalPagesRead;
  final int totalVersesRead;
  final int totalSessionsCount;
  final int totalKhatamCompleted;
  final int totalActiveDays;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;

  const AnalyticsSummary({
    required this.totalReadingSeconds,
    required this.totalPagesRead,
    required this.totalVersesRead,
    required this.totalSessionsCount,
    required this.totalKhatamCompleted,
    required this.totalActiveDays,
    required this.currentStreak,
    required this.longestStreak,
    this.lastActiveDate,
  });

  @override
  List<Object?> get props => [
    totalReadingSeconds,
    totalPagesRead,
    totalVersesRead,
    totalSessionsCount,
    totalKhatamCompleted,
    totalActiveDays,
    currentStreak,
    longestStreak,
    lastActiveDate,
  ];
}
