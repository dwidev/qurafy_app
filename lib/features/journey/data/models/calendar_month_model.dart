import '../../domain/entities/calendar_month.dart';
import 'calendar_day_mark_model.dart';

/// Parser bulan kalender utuh (`GET /api/v1/calendar` §11.1).
class CalendarMonthModel extends CalendarMonth {
  const CalendarMonthModel({
    required super.from,
    required super.to,
    required super.timezone,
    required super.days,
  });

  factory CalendarMonthModel.fromJson(Map<String, dynamic> json) {
    final days = (json['days'] as List<dynamic>? ?? [])
        .map((e) => CalendarDayMarkModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return CalendarMonthModel(
      from: DateTime.tryParse(json['from'] as String? ?? '') ?? DateTime.now(),
      to: DateTime.tryParse(json['to'] as String? ?? '') ?? DateTime.now(),
      timezone: json['timezone'] as String? ?? '',
      days: days,
    );
  }
}
