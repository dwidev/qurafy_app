import 'package:equatable/equatable.dart';

class CompletedPlanItem extends Equatable {
  final String id;
  final String title;
  final int totalDays;
  final int totalReadingMinutes;
  final DateTime completedAt;

  const CompletedPlanItem({
    required this.id,
    required this.title,
    required this.totalDays,
    required this.totalReadingMinutes,
    required this.completedAt,
  });

  @override
  List<Object?> get props => [
    id,
    title,
    totalDays,
    totalReadingMinutes,
    completedAt,
  ];
}
