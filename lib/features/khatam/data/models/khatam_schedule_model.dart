import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/entities/reading_session.dart';
import 'reading_position_model.dart';
import 'reading_session_model.dart';

class KhatamScheduleModel extends KhatamSchedule {
  const KhatamScheduleModel({
    required super.id,
    required super.planId,
    required super.dayNumber,
    required super.scheduledDate,
    required super.startPosition,
    required super.endPosition,
    super.status,
    super.verseCount,
    super.estimatedReading,
    super.sessionSummary,
    super.sessions,
  });

  @override
  KhatamScheduleModel copyWith({
    String? id,
    String? planId,
    int? dayNumber,
    DateTime? scheduledDate,
    ReadingPosition? startPosition,
    ReadingPosition? endPosition,
    String? status,
    int? verseCount,
    String? estimatedReading,
    SessionSummary? sessionSummary,
    List<ReadingSession>? sessions,
  }) {
    return KhatamScheduleModel(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      dayNumber: dayNumber ?? this.dayNumber,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      startPosition:
          (startPosition is ReadingPositionModel
                  ? startPosition
                  : startPosition != null
                  ? ReadingPositionModel(
                      page: startPosition.page,
                      surah: startPosition.surah,
                      verse: startPosition.verse,
                      juz: startPosition.juz,
                      surahName: startPosition.surahName,
                    )
                  : this.startPosition)
              as ReadingPositionModel,
      endPosition:
          (endPosition is ReadingPositionModel
                  ? endPosition
                  : endPosition != null
                  ? ReadingPositionModel(
                      page: endPosition.page,
                      surah: endPosition.surah,
                      verse: endPosition.verse,
                      juz: endPosition.juz,
                      surahName: endPosition.surahName,
                    )
                  : this.endPosition)
              as ReadingPositionModel,
      status: status ?? this.status,
      verseCount: verseCount ?? this.verseCount,
      estimatedReading: estimatedReading ?? this.estimatedReading,
      sessionSummary: sessionSummary ?? this.sessionSummary,
      sessions: sessions ?? this.sessions,
    );
  }

  factory KhatamScheduleModel.fromJson(Map<String, dynamic> json) {
    final startPosRaw = json['startPosition'] ?? {'page': 1};
    final endPosRaw = json['endPosition'] ?? {'page': 1};

    final startPos = ReadingPositionModel.fromJson(
      startPosRaw as Map<String, dynamic>,
    );
    final endPos = ReadingPositionModel.fromJson(
      endPosRaw as Map<String, dynamic>,
    );

    final dateStr =
        json['scheduledDate'] as String? ?? DateTime.now().toIso8601String();

    SessionSummaryModel? sessionSummary;
    if (json['sessionSummary'] is Map<String, dynamic>) {
      sessionSummary = SessionSummaryModel.fromJson(
        json['sessionSummary'] as Map<String, dynamic>,
      );
    } else if (json['session_summary'] is Map<String, dynamic>) {
      sessionSummary = SessionSummaryModel.fromJson(
        json['session_summary'] as Map<String, dynamic>,
      );
    }

    final rawSessions = json['sessions'] as List<dynamic>? ?? [];
    final sessions = rawSessions
        .whereType<Map<String, dynamic>>()
        .map((e) => ReadingSessionModel.fromJson(e))
        .toList();

    return KhatamScheduleModel(
      id: json['id'] as String? ?? '',
      planId: json['planId'] as String? ?? '',
      dayNumber: json['dayNumber'] as int? ?? 1,
      scheduledDate: DateTime.tryParse(dateStr) ?? DateTime.now(),
      startPosition: startPos,
      endPosition: endPos,
      status: json['status'] as String?,
      verseCount: json['verseCount'] as int?,
      estimatedReading: json['estimatedReading'] as String?,
      sessionSummary: sessionSummary,
      sessions: sessions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'planId': planId,
      'dayNumber': dayNumber,
      'scheduledDate': scheduledDate.toIso8601String(),
      'startPosition': (startPosition as ReadingPositionModel).toJson(),
      'endPosition': (endPosition as ReadingPositionModel).toJson(),
      if (status != null) 'status': status,
      if (verseCount != null) 'verseCount': verseCount,
      if (estimatedReading != null) 'estimatedReading': estimatedReading,
      if (sessionSummary != null)
        'sessionSummary': (sessionSummary as SessionSummaryModel).toJson(),
      if (sessions.isNotEmpty)
        'sessions': sessions
            .map((s) => (s as ReadingSessionModel).toJson())
            .toList(),
    };
  }
}
