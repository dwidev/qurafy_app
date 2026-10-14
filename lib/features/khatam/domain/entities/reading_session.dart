import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';

class ReadingSession extends Equatable {
  final String id;
  final String scheduleId;
  final int sessionNumber;
  final Position startPosition;
  final Position endPosition;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;

  const ReadingSession({
    required this.id,
    required this.scheduleId,
    required this.sessionNumber,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
  });

  int get durationMinutes => (durationSeconds / 60).ceil();

  @override
  List<Object?> get props => [
    id,
    scheduleId,
    sessionNumber,
    startPosition,
    endPosition,
    startedAt,
    endedAt,
    durationSeconds,
  ];
}

class SessionSummary extends Equatable {
  final int sessionCount;
  final int totalDurationSeconds;
  final Position? lastReadPosition;

  const SessionSummary({
    required this.sessionCount,
    required this.totalDurationSeconds,
    this.lastReadPosition,
  });

  int get totalDurationMinutes => (totalDurationSeconds / 60).ceil();

  @override
  List<Object?> get props => [
    sessionCount,
    totalDurationSeconds,
    lastReadPosition,
  ];
}
