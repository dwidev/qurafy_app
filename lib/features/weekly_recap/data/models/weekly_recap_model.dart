import '../../../../core/data/reading_duration_parser.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/weekly_recap.dart';

/// DTO untuk [Position] di weekly recap (`docs/api-contract.md` §3.1 dan §8.3).
///
/// Field wire bersifat wajib (enam field). Parser tetap toleran terhadap
/// nilai `null` agar klien tidak crash pada respons server lama yang masih
/// parsial — nilai `null` dikembalikan ke default (`0`/`''`).
class WeeklyRecapPositionModel extends Position {
  const WeeklyRecapPositionModel({
    required super.page,
    required super.surah,
    required super.verse,
    required super.juz,
    required super.surahNameId,
    required super.surahNameArabic,
  });

  factory WeeklyRecapPositionModel.fromJson(Map<String, dynamic> json) {
    return WeeklyRecapPositionModel(
      page: json['page'] as int? ?? 0,
      surah: json['surah'] as int? ?? 0,
      verse: json['verse'] as int? ?? 0,
      juz: json['juz'] as int? ?? 0,
      surahNameId: json['surahNameId'] as String? ?? '',
      surahNameArabic: json['surahNameArabic'] as String? ?? '',
    );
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
    super.sessionId,
    super.scope,
    required super.startedAt,
    required super.endedAt,
    required super.duration,
    super.startPosition,
    super.endPosition,
  });

  factory WeeklyDaySessionModel.fromJson(Map<String, dynamic> json) {
    return WeeklyDaySessionModel(
      sessionId: json['sessionId'] as String?,
      scope: weeklyRecapScopeFromJson(json['scope'] as String?),
      startedAt: json['startedAt'] as String? ?? '',
      endedAt: json['endedAt'] as String? ?? '',
      duration: readingDurationFromJson(json['duration']),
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
      'sessionId': sessionId,
      'scope': scope.name,
      'startedAt': startedAt,
      'endedAt': endedAt,
      'duration': readingDurationToJson(duration),
      'startPosition': startPosition?.toJson(),
      'endPosition': endPosition?.toJson(),
    };
  }
}

class WeeklyDayScheduleModel extends WeeklyDaySchedule {
  const WeeklyDayScheduleModel({
    required super.scope,
    super.planName,
    super.dayNumber,
    super.totalDays,
    super.surahNameId,
    super.surahNameArabic,
    super.startPosition,
    super.endPosition,
    super.duration,
    super.pagesRead,
    super.sessionCount,
    super.reflection,
    super.sessions,
  });

  factory WeeklyDayScheduleModel.fromJson(Map<String, dynamic> json) {
    final sessions = (json['sessions'] as List<dynamic>? ?? [])
        .map((e) => WeeklyDaySessionModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return WeeklyDayScheduleModel(
      scope: weeklyRecapScopeFromJson(json['scope'] as String?),
      planName: json['planName'] as String?,
      dayNumber: json['dayNumber'] as int?,
      totalDays: json['totalDays'] as int?,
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
      duration: readingDurationFromJson(json['duration']),
      pagesRead: json['pagesRead'] as int? ?? 0,
      // `sessionCount` boleh hilang; jatuh ke jumlah sesi yang benar-benar
      // dikirim agar UI tetap bisa menyebut "N sesi" tanpa angka nol palsu.
      sessionCount: json['sessionCount'] as int? ?? sessions.length,
      reflection: json['reflection'] != null
          ? WeeklyDayReflectionModel.fromJson(
              json['reflection'] as Map<String, dynamic>,
            )
          : null,
      sessions: sessions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scope': scope.name,
      'planName': planName,
      'dayNumber': dayNumber,
      'totalDays': totalDays,
      'surahNameId': surahNameId,
      'surahNameArabic': surahNameArabic,
      'startPosition': startPosition?.toJson(),
      'endPosition': endPosition?.toJson(),
      'duration': readingDurationToJson(duration),
      'pagesRead': pagesRead,
      'sessionCount': sessionCount,
      'reflection': (reflection as WeeklyDayReflectionModel?)?.toJson(),
      'sessions': sessions
          .map((e) => (e as WeeklyDaySessionModel).toJson())
          .toList(),
    };
  }
}

class WeeklyDayBreakdownModel extends WeeklyDayBreakdown {
  const WeeklyDayBreakdownModel({
    required super.date,
    required super.dayName,
    required super.status,
    required super.duration,
    super.groupDuration,
    required super.pagesRead,
    super.groupPagesRead,
    required super.isTargetMet,
    super.schedules,
  });

  factory WeeklyDayBreakdownModel.fromJson(Map<String, dynamic> json) {
    return WeeklyDayBreakdownModel(
      date: json['date'] as String? ?? '',
      dayName: json['dayName'] as String? ?? '',
      status: weeklyDayStatusFromJson(json['status'] as String?),
      duration: readingDurationFromJson(json['duration']),
      // `groupDuration` hanya dikirim pada hari yang punya bacaan grup;
      // hari tanpa grup tidak mengirim field ini (lihat contoh §8.3).
      groupDuration: readingDurationFromJson(json['groupDuration']),
      pagesRead: json['pagesRead'] as int? ?? 0,
      groupPagesRead: json['groupPagesRead'] as int? ?? 0,
      isTargetMet: json['isTargetMet'] as bool? ?? false,
      // Hari tanpa jadwal menghilangkan `schedules` seluruhnya (`omitempty`).
      schedules: (json['schedules'] as List<dynamic>? ?? [])
          .map(
            (e) => WeeklyDayScheduleModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'dayName': dayName,
      'status': status.name,
      'duration': readingDurationToJson(duration),
      'groupDuration': readingDurationToJson(groupDuration),
      'pagesRead': pagesRead,
      'groupPagesRead': groupPagesRead,
      'isTargetMet': isTargetMet,
      'schedules': schedules
          .map((e) => (e as WeeklyDayScheduleModel).toJson())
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
    required super.totalReading,
    super.totalPersonalReading,
    super.totalGroupReading,
    required super.totalPagesRead,
    super.totalPersonalPages,
    super.totalGroupPages,
    required super.activeDays,
    super.completedDays,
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
      totalReading: readingDurationFromJson(json['totalReading']),
      totalPersonalReading: readingDurationFromJson(
        json['totalPersonalReading'],
      ),
      totalGroupReading: readingDurationFromJson(json['totalGroupReading']),
      totalPagesRead: json['totalPagesRead'] as int? ?? 0,
      totalPersonalPages: json['totalPersonalPages'] as int? ?? 0,
      totalGroupPages: json['totalGroupPages'] as int? ?? 0,
      activeDays: json['activeDays'] as int? ?? 0,
      completedDays: json['completedDays'] as int? ?? 0,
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
      'totalReading': readingDurationToJson(totalReading),
      'totalPersonalReading': readingDurationToJson(totalPersonalReading),
      'totalGroupReading': readingDurationToJson(totalGroupReading),
      'totalPagesRead': totalPagesRead,
      'totalPersonalPages': totalPersonalPages,
      'totalGroupPages': totalGroupPages,
      'activeDays': activeDays,
      'completedDays': completedDays,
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
