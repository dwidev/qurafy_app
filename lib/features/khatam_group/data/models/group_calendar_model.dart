import '../../domain/entities/khatam_group_analytics.dart';

/// DTO `CalendarDay` (`docs/api-contract.md` §3.20.0, §3.20.14).
class CalendarDayModel extends KhatamCalendarDay {
  const CalendarDayModel({
    required super.date,
    required super.dayNumber,
    required super.status,
    required super.durationMinutes,
  });

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) {
    return CalendarDayModel(
      date:
          DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      dayNumber: json['dayNumber'] as int? ?? 0,
      status: KhatamCalendarDayStatus.fromWire(json['status'] as String?),
      durationMinutes: json['durationMinutes'] as int? ?? 0,
    );
  }
}

/// DTO `GroupCalendar` (`docs/api-contract.md` §3.20.0, §3.20.14).
class GroupCalendarModel extends KhatamGroupCalendar {
  const GroupCalendarModel({
    required super.month,
    required super.year,
    required super.monthLabel,
    required super.totalDurationMinutes,
    required super.activeDays,
    required super.days,
  });

  factory GroupCalendarModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['calendar'] as List<dynamic>? ?? const [];
    return GroupCalendarModel(
      month: json['month'] as int? ?? 0,
      year: json['year'] as int? ?? 0,
      monthLabel: json['monthLabel'] as String? ?? '',
      totalDurationMinutes: json['totalDurationMinutes'] as int? ?? 0,
      activeDays: json['activeDays'] as int? ?? 0,
      days: rawDays
          .whereType<Map<String, dynamic>>()
          .map(CalendarDayModel.fromJson)
          .toList(),
    );
  }
}
