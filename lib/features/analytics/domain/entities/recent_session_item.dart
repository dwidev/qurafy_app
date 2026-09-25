import 'package:equatable/equatable.dart';

import '../../../khatam/domain/entities/reading_position.dart';

class RecentSessionItem extends Equatable {
  final String id;
  final String? planId;
  final String? scheduleId;
  final String title;
  final int? dayNumber;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final int durationMinutes;
  final ReadingPosition? startPosition;
  final ReadingPosition? endPosition;
  final int pagesRead;
  final int versesRead;
  final bool isCompleted;

  const RecentSessionItem({
    required this.id,
    this.planId,
    this.scheduleId,
    required this.title,
    this.dayNumber,
    required this.startedAt,
    this.endedAt,
    required this.durationSeconds,
    required this.durationMinutes,
    this.startPosition,
    this.endPosition,
    required this.pagesRead,
    required this.versesRead,
    required this.isCompleted,
  });

  @override
  List<Object?> get props => [
    id,
    planId,
    scheduleId,
    title,
    dayNumber,
    startedAt,
    endedAt,
    durationSeconds,
    durationSeconds,
    startPosition,
    endPosition,
    pagesRead,
    versesRead,
    isCompleted,
  ];
}
