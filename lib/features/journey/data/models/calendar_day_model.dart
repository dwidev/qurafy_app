import '../../../analytics/domain/entities/analytics_duration.dart';
import '../../domain/entities/calendar_month.dart';
import '../../../khatam_group/data/models/verse_position_model.dart';
import 'calendar_day_mark_model.dart';

/// Parser agenda harian (`GET /api/v1/calendar/day` §11.3).
class CalendarDayModel extends CalendarDay {
  const CalendarDayModel({
    required super.date,
    super.weekStart,
    required super.timezone,
    required super.schedules,
    required super.total,
    required super.completed,
    required super.remaining,
    required super.missed,
    required super.groupMemberCount,
    required super.groupDailyTargetPages,
    required super.plans,
    required super.habits,
    required super.totals,
  });

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) {
    final schedules = (json['schedules'] as List<dynamic>? ?? [])
        .map(
          (e) => CalendarDayScheduleModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();

    final counts = json['counts'] as Map<String, dynamic>? ?? {};
    final groupInfo = json['groupInfo'] as Map<String, dynamic>? ?? {};

    final plans = (json['plans'] as List<dynamic>? ?? [])
        .map((e) => CalendarPlanModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return CalendarDayModel(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      weekStart: DateTime.tryParse(json['weekStart'] as String? ?? ''),
      timezone: json['timezone'] as String? ?? '',
      schedules: schedules,
      total: (counts['total'] as num?)?.toInt() ?? schedules.length,
      completed: (counts['completed'] as num?)?.toInt() ?? 0,
      remaining: (counts['remaining'] as num?)?.toInt() ?? 0,
      missed: (counts['missed'] as num?)?.toInt() ?? 0,
      groupMemberCount: (groupInfo['memberCount'] as num?)?.toInt() ?? 0,
      groupDailyTargetPages:
          (groupInfo['dailyTargetPages'] as num?)?.toInt() ?? 0,
      plans: plans,
      habits: CalendarDayMarkModel.parseHabits(json['habits']),
      totals: CalendarDayMarkModel.parseTotals(json['totals']),
    );
  }
}

class CalendarDayScheduleModel extends CalendarDaySchedule {
  const CalendarDayScheduleModel({
    required super.id,
    required super.system,
    required super.sourceId,
    required super.sourceName,
    required super.title,
    required super.subtitle,
    required super.status,
    required super.dayNumber,
    super.startTime,
    super.endTime,
    super.prayerWindow,
    super.startedAt,
    super.endedAt,
    super.completedAt,
    super.start,
    super.end,
    required super.verseCount,
    required super.estimatedReading,
    super.readingDuration,
    super.juz,
    required super.isMine,
    required super.isOpenForRelay,
    required super.isOverdue,
    super.member,
    super.resumeFrom,
    super.deepLink,
  });

  factory CalendarDayScheduleModel.fromJson(Map<String, dynamic> json) {
    return CalendarDayScheduleModel(
      id: json['id'] as String? ?? '',
      system: CalendarSystem.fromWire(json['system'] as String?),
      sourceId: json['sourceId'] as String? ?? '',
      sourceName: json['sourceName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      status: json['status'] as String? ?? '',
      dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 0,
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      prayerWindow: json['prayerWindow'] as String?,
      startedAt: _parseDateTime(json['startedAt']),
      endedAt: _parseDateTime(json['endedAt']),
      completedAt: _parseDateTime(json['completedAt']),
      start: VersePositionModel.tryFromJson(json['start']),
      end: VersePositionModel.tryFromJson(json['end']),
      verseCount: (json['verseCount'] as num?)?.toInt() ?? 0,
      estimatedReading: json['estimatedReading'] as String? ?? '',
      readingDuration: parseReadingDuration(json['readingDuration']),
      juz: CalendarDayMarkModel.parseJuz(json['juz']),
      isMine: json['isMine'] as bool? ?? false,
      isOpenForRelay: json['isOpenForRelay'] as bool? ?? false,
      isOverdue: json['isOverdue'] as bool? ?? false,
      member: _parseMember(json['member']),
      resumeFrom: VersePositionModel.tryFromJson(json['resumeFrom']),
      deepLink: _parseDeepLink(json['deepLink']),
    );
  }

  static DateTime? _parseDateTime(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  /// `null`-safe parser untuk `readingDuration` — `null` bila field absen
  /// (porsi grup) atau bukan objek durasi yang sah. Memakai ulang
  /// [AnalyticsDuration] (objek durasi terpadu), bukan type baru.
  static AnalyticsDuration? parseReadingDuration(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final seconds = (json['seconds'] as num?)?.toInt();
    if (seconds == null) return null;
    return AnalyticsDuration(
      seconds: seconds,
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      hours: (json['hours'] as num?)?.toDouble() ?? 0,
    );
  }

  static CalendarGroupMember? _parseMember(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    return CalendarGroupMember(
      id: raw['id'] as String? ?? '',
      name: raw['name'] as String? ?? '',
      image: raw['image'] as String?,
    );
  }

  static CalendarDeepLink? _parseDeepLink(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    return CalendarDeepLink(
      kind: raw['kind'] as String? ?? '',
      scheduleId: raw['scheduleId'] as String?,
      groupId: raw['groupId'] as String?,
      slotId: raw['slotId'] as String?,
    );
  }
}

class CalendarPlanModel extends CalendarPlan {
  const CalendarPlanModel({
    required super.system,
    required super.sourceId,
    required super.sourceName,
    required super.status,
    required super.hasSchedulesToday,
  });

  factory CalendarPlanModel.fromJson(Map<String, dynamic> json) {
    return CalendarPlanModel(
      system: CalendarSystem.fromWire(json['system'] as String?),
      sourceId: json['sourceId'] as String? ?? '',
      sourceName: json['sourceName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      hasSchedulesToday: json['hasSchedulesToday'] as bool? ?? false,
    );
  }
}
