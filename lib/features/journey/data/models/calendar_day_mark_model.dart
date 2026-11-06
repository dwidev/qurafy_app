import '../../domain/entities/calendar_month.dart';

/// Parser penanda hari untuk grid bulanan (`GET /api/v1/calendar` §11.1).
///
/// Toleran terhadap field yang hilang: `days[]` wajib lengkap, tapi satu field
/// yang absen tidak boleh menjatuhkan seluruh bulan.
class CalendarDayMarkModel extends CalendarDayMark {
  const CalendarDayMarkModel({
    required super.date,
    required super.isToday,
    required super.schedules,
    required super.habits,
    required super.totals,
  });

  factory CalendarDayMarkModel.fromJson(Map<String, dynamic> json) {
    final schedules = (json['schedules'] as List<dynamic>? ?? [])
        .map(
          (e) =>
              CalendarDayMarkScheduleModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();

    return CalendarDayMarkModel(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      isToday: json['isToday'] as bool? ?? false,
      schedules: schedules,
      habits: parseHabits(json['habits']),
      totals: parseTotals(json['totals']),
    );
  }

  /// `null`-safe parser untuk `habits[]` — absen/kosong berarti `[]`.
  static List<CalendarHabit> parseHabits(Object? json) {
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(CalendarHabitModel.fromJson)
        .toList();
  }

  /// `null`-safe parser untuk objek juz — dipakai bersama model mingguan & harian.
  static CalendarJuz? parseJuz(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final label = json['label'] as String?;
    final juz = (json['juz'] as num?)?.toInt();
    if (label == null && juz == null) return null;
    return CalendarJuz(label: label ?? '', juz: juz ?? 0);
  }

  /// `null`-safe parser untuk objek totals — dipakai bersama model harian.
  static CalendarTotals parseTotals(Object? json) {
    if (json is! Map<String, dynamic>) return CalendarTotals.zero;
    return CalendarTotals(
      seconds: (json['seconds'] as num?)?.toInt() ?? 0,
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      hours: (json['hours'] as num?)?.toDouble() ?? 0,
      pagesRead: (json['pagesRead'] as num?)?.toInt() ?? 0,
      isTargetMet: json['isTargetMet'] as bool? ?? false,
    );
  }
}

class CalendarHabitModel extends CalendarHabit {
  const CalendarHabitModel({
    required super.id,
    required super.title,
    required super.iconKey,
    required super.mode,
    required super.value,
    super.target,
    required super.status,
  });

  factory CalendarHabitModel.fromJson(Map<String, dynamic> json) {
    return CalendarHabitModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? '',
      mode: json['mode'] as String? ?? 'done',
      value: (json['value'] as num?)?.toInt() ?? 0,
      target: (json['target'] as num?)?.toInt(),
      status: json['status'] as String? ?? 'inProgress',
    );
  }
}

class CalendarDayMarkScheduleModel extends CalendarDayMarkSchedule {
  const CalendarDayMarkScheduleModel({
    required super.system,
    required super.sourceId,
    required super.sourceName,
    required super.status,
    required super.dayNumber,
    super.juz,
  });

  factory CalendarDayMarkScheduleModel.fromJson(Map<String, dynamic> json) {
    return CalendarDayMarkScheduleModel(
      system: CalendarSystem.fromWire(json['system'] as String?),
      sourceId: json['sourceId'] as String? ?? '',
      sourceName: json['sourceName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 0,
      juz: CalendarDayMarkModel.parseJuz(json['juz']),
    );
  }
}
