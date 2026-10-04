import '../../domain/entities/weekly_recap.dart';

class WeeklyRecapPositionModel extends WeeklyRecapPosition {
  const WeeklyRecapPositionModel({
    super.page,
    super.surah,
    super.verse,
    super.juz,
    super.surahName,
    super.surahNameAr,
  });

  factory WeeklyRecapPositionModel.fromJson(Map<String, dynamic> json) {
    return WeeklyRecapPositionModel(
      page: json['page'] as int?,
      surah: json['surah'] as int?,
      verse: json['verse'] as int?,
      juz: json['juz'] as int?,
      surahName: json['surahName'] as String?,
      surahNameAr: json['surahNameAr'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'surah': surah,
      'verse': verse,
      'juz': juz,
      'surahName': surahName,
      'surahNameAr': surahNameAr,
    };
  }
}

class WeeklyDayReflectionModel extends WeeklyDayReflection {
  const WeeklyDayReflectionModel({
    required super.feelingEmoji,
    required super.feelingLabel,
    super.notePreview,
    super.encryptedContent,
    super.encryptionIv,
    super.note,
  });

  factory WeeklyDayReflectionModel.fromJson(Map<String, dynamic> json) {
    return WeeklyDayReflectionModel(
      feelingEmoji: json['feelingEmoji'] as String? ?? '',
      feelingLabel: json['feelingLabel'] as String? ?? '',
      notePreview: json['notePreview'] as String?,
      encryptedContent: json['encryptedContent'] as String?,
      encryptionIv: json['encryptionIv'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'feelingEmoji': feelingEmoji,
      'feelingLabel': feelingLabel,
      'notePreview': notePreview,
      'encryptedContent': encryptedContent,
      'encryptionIv': encryptionIv,
    };
  }
}

class WeeklyDaySessionModel extends WeeklyDaySession {
  const WeeklyDaySessionModel({
    required super.startedAt,
    required super.endedAt,
    required super.durationSeconds,
    super.startPosition,
    super.endPosition,
  });

  factory WeeklyDaySessionModel.fromJson(Map<String, dynamic> json) {
    return WeeklyDaySessionModel(
      startedAt: json['startedAt'] as String? ?? '',
      endedAt: json['endedAt'] as String? ?? '',
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      startPosition: json['startPosition'] != null
          ? WeeklyRecapPositionModel.fromJson(
              json['startPosition'] as Map<String, dynamic>,
            )
          : null,
      endPosition: json['endPosition'] != null
          ? WeeklyRecapPositionModel.fromJson(
              json['endPosition'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startedAt': startedAt,
      'endedAt': endedAt,
      'durationSeconds': durationSeconds,
      'startPosition': (startPosition as WeeklyRecapPositionModel?)?.toJson(),
      'endPosition': (endPosition as WeeklyRecapPositionModel?)?.toJson(),
    };
  }
}

class WeeklyDayBreakdownModel extends WeeklyDayBreakdown {
  const WeeklyDayBreakdownModel({
    required super.date,
    required super.dayName,
    required super.status,
    required super.durationMinutes,
    required super.pagesRead,
    required super.isTargetMet,
    super.planName,
    super.surahNameId,
    super.surahNameArabic,
    super.startPosition,
    super.endPosition,
    super.reflection,
    super.sessions,
  });

  factory WeeklyDayBreakdownModel.fromJson(Map<String, dynamic> json) {
    return WeeklyDayBreakdownModel(
      date: json['date'] as String? ?? '',
      dayName: json['dayName'] as String? ?? '',
      status: weeklyDayStatusFromJson(json['status'] as String?),
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      pagesRead: json['pagesRead'] as int? ?? 0,
      isTargetMet: json['isTargetMet'] as bool? ?? false,
      planName: json['planName'] as String?,
      surahNameId: json['surahNameId'] as String?,
      surahNameArabic: json['surahNameArabic'] as String?,
      startPosition: json['startPosition'] != null
          ? WeeklyRecapPositionModel.fromJson(
              json['startPosition'] as Map<String, dynamic>,
            )
          : null,
      endPosition: json['endPosition'] != null
          ? WeeklyRecapPositionModel.fromJson(
              json['endPosition'] as Map<String, dynamic>,
            )
          : null,
      reflection: json['reflection'] != null
          ? WeeklyDayReflectionModel.fromJson(
              json['reflection'] as Map<String, dynamic>,
            )
          : null,
      sessions: (json['sessions'] as List<dynamic>? ?? [])
          .map((e) => WeeklyDaySessionModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'dayName': dayName,
      'status': status.name,
      'durationMinutes': durationMinutes,
      'pagesRead': pagesRead,
      'isTargetMet': isTargetMet,
      'planName': planName,
      'surahNameId': surahNameId,
      'surahNameArabic': surahNameArabic,
      'startPosition': (startPosition as WeeklyRecapPositionModel?)?.toJson(),
      'endPosition': (endPosition as WeeklyRecapPositionModel?)?.toJson(),
      'reflection': (reflection as WeeklyDayReflectionModel?)?.toJson(),
      'sessions': sessions
          .map((e) => (e as WeeklyDaySessionModel).toJson())
          .toList(),
    };
  }
}

class WeeklyRecapModel extends WeeklyRecap {
  const WeeklyRecapModel({
    required super.weekStart,
    required super.weekEnd,
    required super.weekLabel,
    required super.isEmpty,
    required super.totalDurationMinutes,
    required super.totalPagesRead,
    required super.activeDays,
    required super.targetMetDays,
    required super.missedDays,
    required super.pausedDays,
    required super.dailyBreakdown,
    super.planId,
    super.planName,
  });

  factory WeeklyRecapModel.fromJson(Map<String, dynamic> json) {
    return WeeklyRecapModel(
      weekStart: json['weekStart'] as String? ?? '',
      weekEnd: json['weekEnd'] as String? ?? '',
      weekLabel: json['weekLabel'] as String? ?? '',
      isEmpty: json['isEmpty'] as bool? ?? false,
      totalDurationMinutes: json['totalDurationMinutes'] as int? ?? 0,
      totalPagesRead: json['totalPagesRead'] as int? ?? 0,
      activeDays: json['activeDays'] as int? ?? 0,
      targetMetDays: json['targetMetDays'] as int? ?? 0,
      missedDays: json['missedDays'] as int? ?? 0,
      pausedDays: json['pausedDays'] as int? ?? 0,
      planId: json['planId'] as String?,
      planName: json['planName'] as String?,
      dailyBreakdown: (json['dailyBreakdown'] as List<dynamic>? ?? [])
          .map(
            (e) => WeeklyDayBreakdownModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekStart': weekStart,
      'weekEnd': weekEnd,
      'weekLabel': weekLabel,
      'isEmpty': isEmpty,
      'totalDurationMinutes': totalDurationMinutes,
      'totalPagesRead': totalPagesRead,
      'activeDays': activeDays,
      'targetMetDays': targetMetDays,
      'missedDays': missedDays,
      'pausedDays': pausedDays,
      'planId': planId,
      'planName': planName,
      'dailyBreakdown': dailyBreakdown
          .map((e) => (e as WeeklyDayBreakdownModel).toJson())
          .toList(),
    };
  }
}
