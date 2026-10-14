import '../../domain/entities/khatam_archive_day.dart';
import '../../domain/entities/khatam_archive_detail.dart';
import 'khatam_archive_model.dart';
import 'reading_position_model.dart';

class KhatamArchiveDetailModel extends KhatamArchiveDetail {
  const KhatamArchiveDetailModel({
    required super.archive,
    required super.readingDays,
  });

  factory KhatamArchiveDetailModel.fromJson(Map<String, dynamic> json) {
    final readingHistory = json['readingHistory'] as Map<String, dynamic>;
    final rawDays = readingHistory['days'] as List<dynamic>;

    return KhatamArchiveDetailModel(
      archive: KhatamArchiveModel.fromJson(
        json['archive'] as Map<String, dynamic>,
      ),
      readingDays: rawDays
          .map(
            (day) =>
                KhatamArchiveDayModel.fromJson(day as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }
}

class KhatamArchiveDayModel extends KhatamArchiveDay {
  const KhatamArchiveDayModel({
    required super.scheduleId,
    required super.dayNumber,
    required super.scheduledDate,
    required super.startPosition,
    required super.endPosition,
    required super.status,
    required super.sessions,
  });

  factory KhatamArchiveDayModel.fromJson(Map<String, dynamic> json) {
    final rawEndPosition = json['endPosition'];
    final rawSessions = json['sessions'] as List<dynamic>;

    return KhatamArchiveDayModel(
      scheduleId: json['scheduleId'] as String,
      dayNumber: json['dayNumber'] as int,
      scheduledDate: _parseDateOnly(json['scheduledDate'] as String),
      startPosition: ReadingPositionModel.fromJson(
        json['startPosition'] as Map<String, dynamic>,
      ),
      endPosition: rawEndPosition == null
          ? null
          : ReadingPositionModel.fromJson(
              rawEndPosition as Map<String, dynamic>,
            ),
      status: json['status'] as String?,
      sessions: rawSessions
          .map(
            (session) => KhatamArchiveSessionModel.fromJson(
              session as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
    );
  }
}

DateTime _parseDateOnly(String value) {
  final date = DateTime.parse(value);
  return DateTime(date.year, date.month, date.day);
}

class KhatamArchiveSessionModel extends KhatamArchiveSession {
  const KhatamArchiveSessionModel({
    required super.sessionId,
    required super.sessionNumber,
    required super.startPosition,
    required super.endPosition,
    required super.startedAt,
    required super.endedAt,
    required super.durationSeconds,
  });

  factory KhatamArchiveSessionModel.fromJson(Map<String, dynamic> json) {
    final rawEndPosition = json['endPosition'];
    final rawEndedAt = json['endedAt'];

    return KhatamArchiveSessionModel(
      sessionId: json['sessionId'] as String,
      sessionNumber: json['sessionNumber'] as int,
      startPosition: ReadingPositionModel.fromJson(
        json['startPosition'] as Map<String, dynamic>,
      ),
      endPosition: rawEndPosition == null
          ? null
          : ReadingPositionModel.fromJson(
              rawEndPosition as Map<String, dynamic>,
            ),
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: rawEndedAt == null ? null : DateTime.parse(rawEndedAt as String),
      durationSeconds: json['durationSeconds'] as int?,
    );
  }
}
