import '../../../analytics/data/models/analytics_duration_model.dart';
import '../../domain/entities/khatam_group_analytics.dart';

/// DTO `CalendarDay` (`docs/api-contract.md` §3.20.0, §3.20.14).
class CalendarDayModel extends KhatamCalendarDay {
  const CalendarDayModel({
    required super.date,
    required super.dayNumber,
    required super.status,
    required super.duration,
  });

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) {
    return CalendarDayModel(
      date:
          DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      dayNumber: json['dayNumber'] as int? ?? 0,
      status: KhatamCalendarDayStatus.fromWire(json['status'] as String?),
      duration: AnalyticsDurationModel.fromJson(json['duration']),
    );
  }
}

/// DTO `GroupCalendar` (`docs/api-contract.md` §3.20.0, §3.20.14).
class GroupCalendarModel extends KhatamGroupCalendar {
  const GroupCalendarModel({
    required super.month,
    required super.year,
    required super.monthLabel,
    required super.totalDuration,
    required super.activeDays,
    required super.days,
  });

  factory GroupCalendarModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['calendar'] as List<dynamic>? ?? const [];
    return GroupCalendarModel(
      month: json['month'] as int? ?? 0,
      year: json['year'] as int? ?? 0,
      monthLabel: json['monthLabel'] as String? ?? '',
      totalDuration: AnalyticsDurationModel.fromJson(json['totalDuration']),
      activeDays: json['activeDays'] as int? ?? 0,
      days: rawDays
          .whereType<Map<String, dynamic>>()
          .map(CalendarDayModel.fromJson)
          .toList(),
    );
  }
}
