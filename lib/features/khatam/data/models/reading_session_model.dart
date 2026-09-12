import '../../domain/entities/reading_session.dart';
import 'reading_position_model.dart';

class ReadingSessionModel extends ReadingSession {
  const ReadingSessionModel({
    required super.id,
    required super.scheduleId,
    required super.sessionNumber,
    required super.startPosition,
    required super.endPosition,
    required super.startedAt,
    required super.endedAt,
    required super.durationSeconds,
  });

  factory ReadingSessionModel.fromJson(Map<String, dynamic> json) {
    return ReadingSessionModel(
      id: json['id'] as String? ?? json['sessionId'] as String? ?? '',
      scheduleId:
          json['scheduleId'] as String? ?? json['schedule_id'] as String? ?? '',
      sessionNumber:
          json['sessionNumber'] as int? ?? json['session_number'] as int? ?? 1,
      startPosition: json['startPosition'] is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              json['startPosition'] as Map<String, dynamic>,
            )
          : json['start_position'] is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              json['start_position'] as Map<String, dynamic>,
            )
          : const ReadingPositionModel(),
      endPosition: json['endPosition'] is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              json['endPosition'] as Map<String, dynamic>,
            )
          : json['end_position'] is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              json['end_position'] as Map<String, dynamic>,
            )
          : const ReadingPositionModel(),
      startedAt:
          DateTime.tryParse(
            json['startedAt'] as String? ?? json['started_at'] as String? ?? '',
          ) ??
          DateTime.now(),
      endedAt:
          DateTime.tryParse(
            json['endedAt'] as String? ?? json['ended_at'] as String? ?? '',
          ) ??
          DateTime.now(),
      durationSeconds:
          json['durationSeconds'] as int? ??
          json['duration_seconds'] as int? ??
          0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scheduleId': scheduleId,
      'sessionNumber': sessionNumber,
      'startPosition': (startPosition as ReadingPositionModel).toJson(),
      'endPosition': (endPosition as ReadingPositionModel).toJson(),
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'durationSeconds': durationSeconds,
    };
  }
}

class SessionSummaryModel extends SessionSummary {
  const SessionSummaryModel({
    required super.sessionCount,
    required super.totalDurationSeconds,
    super.lastReadPosition,
  });

  factory SessionSummaryModel.fromJson(Map<String, dynamic> json) {
    ReadingPositionModel? lastPos;
    if (json['lastReadPosition'] is Map<String, dynamic>) {
      lastPos = ReadingPositionModel.fromJson(
        json['lastReadPosition'] as Map<String, dynamic>,
      );
    } else if (json['last_read_position'] is Map<String, dynamic>) {
      lastPos = ReadingPositionModel.fromJson(
        json['last_read_position'] as Map<String, dynamic>,
      );
    }

    return SessionSummaryModel(
      sessionCount:
          json['sessionCount'] as int? ?? json['session_count'] as int? ?? 0,
      totalDurationSeconds:
          json['totalDurationSeconds'] as int? ??
          json['total_duration_seconds'] as int? ??
          0,
      lastReadPosition: lastPos,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionCount': sessionCount,
      'totalDurationSeconds': totalDurationSeconds,
      if (lastReadPosition != null)
        'lastReadPosition': (lastReadPosition as ReadingPositionModel).toJson(),
    };
  }
}
