import 'package:flutter/material.dart';

import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/reading_session.dart';
import '../../domain/entities/schedule_reflection.dart';
import 'schedule_reflection_model.dart';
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
    super.isLocked = false,
    super.lockReason,
    super.isPaused = false,
    super.pausedUntil,
    super.sessionSummary,
    super.sessions,
    super.reflection,
  });

  @override
  KhatamScheduleModel copyWith({
    String? id,
    String? planId,
    int? dayNumber,
    DateTime? scheduledDate,
    Position? startPosition,
    Position? endPosition,
    String? status,
    int? verseCount,
    String? estimatedReading,
    bool? isLocked,
    String? lockReason,
    bool? isPaused,
    DateTime? pausedUntil,
    ValueGetter? sessionSummary,
    List<ReadingSession>? sessions,
    ScheduleReflection? reflection,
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
                      surahNameId: startPosition.surahNameId,
                      surahNameArabic: startPosition.surahNameArabic,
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
                      surahNameId: endPosition.surahNameId,
                      surahNameArabic: endPosition.surahNameArabic,
                    )
                  : this.endPosition)
              as ReadingPositionModel,
      status: status ?? this.status,
      verseCount: verseCount ?? this.verseCount,
      estimatedReading: estimatedReading ?? this.estimatedReading,
      isLocked: isLocked ?? this.isLocked,
      lockReason: lockReason ?? this.lockReason,
      isPaused: isPaused ?? this.isPaused,
      pausedUntil: pausedUntil ?? this.pausedUntil,
      sessionSummary: sessionSummary != null
          ? sessionSummary()
          : this.sessionSummary,
      sessions: sessions ?? this.sessions,
      reflection: reflection ?? this.reflection,
    );
  }

  factory KhatamScheduleModel.fromJson(Map<String, dynamic> json) {
    final startPos = json['startPosition'] is Map<String, dynamic>
        ? ReadingPositionModel.fromJson(
            json['startPosition'] as Map<String, dynamic>,
          )
        : const ReadingPositionModel.onlyPage(1);

    final endPos = json['endPosition'] is Map<String, dynamic>
        ? ReadingPositionModel.fromJson(
            json['endPosition'] as Map<String, dynamic>,
          )
        : const ReadingPositionModel.onlyPage(1);

    final dateStr =
        json['scheduledDate'] as String? ?? DateTime.now().toIso8601String();

    SessionSummaryModel? sessionSummary;
    if (json['sessionSummary'] is Map<String, dynamic>) {
      sessionSummary = SessionSummaryModel.fromJson(
        json['sessionSummary'] as Map<String, dynamic>,
      );
    }

    final rawSessions = json['sessions'] as List<dynamic>? ?? [];
    final sessions = rawSessions
        .whereType<Map<String, dynamic>>()
        .map((e) => ReadingSessionModel.fromJson(e))
        .toList();

    final reflectionObj = json['reflection'] as Map<String, dynamic>?;
    final reflection = reflectionObj != null
        ? ScheduleReflectionModel.fromJson(reflectionObj).toDomain()
        : null;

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
      isLocked: json['isLocked'] as bool? ?? false,
      lockReason: json['lockReason'] as String?,
      isPaused: json['isPaused'] as bool? ?? false,
      pausedUntil: json['pausedUntil'] != null
          ? DateTime.tryParse(json['pausedUntil'] as String)
          : null,
      sessionSummary: sessionSummary,
      sessions: sessions,
      reflection: reflection,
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
      'isLocked': isLocked,
      if (lockReason != null) 'lockReason': lockReason,
      'isPaused': isPaused,
      if (pausedUntil != null) 'pausedUntil': pausedUntil!.toIso8601String(),
      if (sessionSummary != null)
        'sessionSummary': (sessionSummary as SessionSummaryModel).toJson(),
      if (sessions.isNotEmpty)
        'sessions': sessions
            .map((s) => (s as ReadingSessionModel).toJson())
            .toList(),
      if (reflection != null)
        'reflection': (reflection is ScheduleReflectionModel)
            ? (reflection as ScheduleReflectionModel).toJson()
            : ScheduleReflectionModel(
                id: reflection!.id,
                scheduleId: reflection!.scheduleId,
                feelingEmoji: reflection!.feelingEmoji,
                feelingLabel: reflection!.feelingLabel,
                encryptedContent: reflection!.encryptedContent,
                encryptionIv: reflection!.encryptionIv,
                createdAt: reflection!.createdAt?.toIso8601String(),
              ).toJson(),
    };
  }
}
