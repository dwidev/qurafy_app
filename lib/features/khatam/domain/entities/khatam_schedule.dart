import 'package:equatable/equatable.dart';

import 'reading_position.dart';

class KhatamSchedule extends Equatable {
  final String id;
  final String planId;
  final int dayNumber;
  final DateTime scheduledDate;
  final ReadingPosition startPosition;
  final ReadingPosition endPosition;
  final String? status; // 'completed', 'missed', or null

  const KhatamSchedule({
    required this.id,
    required this.planId,
    required this.dayNumber,
    required this.scheduledDate,
    required this.startPosition,
    required this.endPosition,
    this.status,
  });

  bool get isCompleted => status == 'completed';
  bool get isMissed => status == 'missed';

  int get targetPagesCount =>
      ((endPosition.page ?? 1) - (startPosition.page ?? 1)) + 1;

  @override
  List<Object?> get props => [
    id,
    planId,
    dayNumber,
    scheduledDate,
    startPosition,
    endPosition,
    status,
  ];
}
