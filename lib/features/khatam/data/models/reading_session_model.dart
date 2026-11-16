import '../../../../core/data/reading_duration_parser.dart';
import '../../../milestone/data/models/milestone_overlay_model.dart';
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
    required super.duration,
    super.resumePosition,
    super.milestone,
  });

  factory ReadingSessionModel.fromJson(Map<String, dynamic> json) {
    final sessionId =
        json['sessionId'] as String? ?? json['id'] as String? ?? '';
    final scheduleId = json['scheduleId'] as String? ?? '';
    final sessionNumber = json['sessionNumber'] as int? ?? 1;

    return ReadingSessionModel(
      id: sessionId,
      scheduleId: scheduleId,
      sessionNumber: sessionNumber,
      startPosition: json['startPosition'] is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              json['startPosition'] as Map<String, dynamic>,
            )
          : const ReadingPositionModel.empty(),
      endPosition: json['endPosition'] is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              json['endPosition'] as Map<String, dynamic>,
            )
          : const ReadingPositionModel.empty(),
      startedAt:
          DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      endedAt:
          DateTime.tryParse(json['endedAt'] as String? ?? '') ?? DateTime.now(),
      duration: readingDurationFromJson(json['duration']),
      resumePosition:
          json['sessionSummary'] is Map<String, dynamic> &&
              (json['sessionSummary'] as Map<String, dynamic>)['resumePosition']
                  is Map<String, dynamic>
          ? ReadingPositionModel.fromJson(
              (json['sessionSummary'] as Map<String, dynamic>)['resumePosition']
                  as Map<String, dynamic>,
            )
          : null,
      milestone: MilestoneOverlayModel.tryFromJson(json['milestone']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': id,
      'scheduleId': scheduleId,
      'sessionNumber': sessionNumber,
      'startPosition': (startPosition as ReadingPositionModel).toJson(),
      'endPosition': (endPosition as ReadingPositionModel).toJson(),
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'duration': readingDurationToJson(duration),
    };
  }
}

class SessionSummaryModel extends SessionSummary {
  const SessionSummaryModel({
    required super.sessionCount,
    required super.totalDuration,
    super.lastReadPosition,
    super.resumePosition,
  });

  factory SessionSummaryModel.fromJson(Map<String, dynamic> json) {
    ReadingPositionModel? lastPos;
    if (json['lastReadPosition'] is Map<String, dynamic>) {
      lastPos = ReadingPositionModel.fromJson(
        json['lastReadPosition'] as Map<String, dynamic>,
      );
    }

    ReadingPositionModel? resumePos;
    if (json['resumePosition'] is Map<String, dynamic>) {
      resumePos = ReadingPositionModel.fromJson(
        json['resumePosition'] as Map<String, dynamic>,
      );
    }

    return SessionSummaryModel(
      sessionCount: json['sessionCount'] as int? ?? 0,
      totalDuration: readingDurationFromJson(json['totalDuration']),
      lastReadPosition: lastPos,
      resumePosition: resumePos,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionCount': sessionCount,
      'totalDuration': readingDurationToJson(totalDuration),
      if (lastReadPosition != null)
        'lastReadPosition': (lastReadPosition as ReadingPositionModel).toJson(),
      if (resumePosition != null)
        'resumePosition': (resumePosition as ReadingPositionModel).toJson(),
    };
  }
}
