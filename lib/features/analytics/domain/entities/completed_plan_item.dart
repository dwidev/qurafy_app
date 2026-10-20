import 'package:equatable/equatable.dart';

import 'analytics_duration.dart';

class CompletedPlanItem extends Equatable {
  final String id;
  final String title;
  final int totalDays;
  final AnalyticsDuration totalReading;
  final DateTime completedAt;

  const CompletedPlanItem({
    required this.id,
    required this.title,
    required this.totalDays,
    required this.totalReading,
    required this.completedAt,
  });

  @override
  List<Object?> get props => [
    id,
    title,
    totalDays,
    totalReading,
    completedAt,
  ];
}
