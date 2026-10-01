import 'package:equatable/equatable.dart';

import 'reading_position.dart';

class KhatamArchiveDay extends Equatable {
  const KhatamArchiveDay({
    required this.scheduleId,
    required this.dayNumber,
    required this.scheduledDate,
    required this.startPosition,
    required this.endPosition,
    required this.status,
    required this.sessions,
  });

  final String scheduleId;
  final int dayNumber;
  final DateTime scheduledDate;
  final ReadingPosition startPosition;
  final ReadingPosition? endPosition;
  final String? status;
  final List<KhatamArchiveSession> sessions;

  @override
  List<Object?> get props => [
    scheduleId,
    dayNumber,
    scheduledDate,
    startPosition,
    endPosition,
    status,
    sessions,
  ];
}

class KhatamArchiveSession extends Equatable {
  const KhatamArchiveSession({
    required this.sessionId,
    required this.sessionNumber,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
  });

  final String sessionId;
  final int sessionNumber;
  final ReadingPosition startPosition;
  final ReadingPosition? endPosition;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? durationSeconds;

  @override
  List<Object?> get props => [
    sessionId,
    sessionNumber,
    startPosition,
    endPosition,
    startedAt,
    endedAt,
    durationSeconds,
  ];
}
