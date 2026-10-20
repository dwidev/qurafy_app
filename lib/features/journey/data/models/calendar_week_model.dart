import '../../domain/entities/calendar_month.dart';
import 'calendar_day_mark_model.dart';

/// Parser strip mingguan (`GET /api/v1/calendar/week` §11.2).
class CalendarWeekModel extends CalendarWeek {
  const CalendarWeekModel({
    required super.weekStart,
    required super.weekEnd,
    required super.timezone,
    required super.days,
  });

  factory CalendarWeekModel.fromJson(Map<String, dynamic> json) {
    final days = (json['days'] as List<dynamic>? ?? [])
        .map((e) => CalendarWeekDayModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return CalendarWeekModel(
      weekStart:
          DateTime.tryParse(json['weekStart'] as String? ?? '') ??
          DateTime.now(),
      weekEnd:
          DateTime.tryParse(json['weekEnd'] as String? ?? '') ?? DateTime.now(),
      timezone: json['timezone'] as String? ?? '',
      days: days,
    );
  }
}

class CalendarWeekDayModel extends CalendarWeekDay {
  const CalendarWeekDayModel({
    required super.date,
    required super.dayName,
    required super.isToday,
    required super.hasContent,
    required super.systems,
    super.juz,
  });

  factory CalendarWeekDayModel.fromJson(Map<String, dynamic> json) {
    return CalendarWeekDayModel(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      dayName: json['dayName'] as String? ?? '',
      isToday: json['isToday'] as bool? ?? false,
      hasContent: json['hasContent'] as bool? ?? false,
      systems: (json['systems'] as List<dynamic>? ?? [])
          .map((e) => CalendarSystem.fromWire(e as String?))
          .toList(),
      juz: CalendarDayMarkModel.parseJuz(json['juz']),
    );
  }
}
