import '../../domain/entities/monthly_overview.dart';

class MonthlyOverviewModel extends MonthlyOverview {
  const MonthlyOverviewModel({
    required super.month,
    required super.year,
    required super.monthLabel,
    required super.totalDurationSeconds,
    required super.totalPagesRead,
    required super.totalVersesRead,
    required super.juzEstimate,
    required super.completionPercentage,
    required super.weeksBreakdown,
    required super.calendar,
  });

  factory MonthlyOverviewModel.fromJson(Map<String, dynamic> json) {
    return MonthlyOverviewModel(
      month: json['month'] as String? ?? '',
      year: json['year'] as int? ?? DateTime.now().year,
      monthLabel: json['monthLabel'] as String? ?? '',
      totalDurationSeconds: json['totalDurationSeconds'] as int? ?? 0,
      totalPagesRead: json['totalPagesRead'] as int? ?? 0,
      totalVersesRead: json['totalVersesRead'] as int? ?? 0,
      juzEstimate: (json['juzEstimate'] as num?)?.toDouble() ?? 0.0,
      completionPercentage: json['completionPercentage'] as int? ?? 0,
      weeksBreakdown: (json['weeksBreakdown'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                MonthlyWeekBreakdownModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      calendar: (json['calendar'] as List<dynamic>? ?? [])
          .map(
            (e) => MonthlyCalendarDayModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'month': month,
      'year': year,
      'monthLabel': monthLabel,
      'totalDurationSeconds': totalDurationSeconds,
      'totalPagesRead': totalPagesRead,
      'totalVersesRead': totalVersesRead,
      'juzEstimate': juzEstimate,
      'completionPercentage': completionPercentage,
      'weeksBreakdown': weeksBreakdown
          .map((e) => (e as MonthlyWeekBreakdownModel).toJson())
          .toList(),
      'calendar': calendar
          .map((e) => (e as MonthlyCalendarDayModel).toJson())
          .toList(),
    };
  }
}

class MonthlyWeekBreakdownModel extends MonthlyWeekBreakdownItem {
  const MonthlyWeekBreakdownModel({
    required super.weekNumber,
    required super.label,
    required super.pagesRead,
    required super.durationMinutes,
    required super.activeDays,
  });

  factory MonthlyWeekBreakdownModel.fromJson(Map<String, dynamic> json) {
    return MonthlyWeekBreakdownModel(
      weekNumber: json['weekNumber'] as int? ?? 1,
      label: json['label'] as String? ?? '',
      pagesRead: json['pagesRead'] as int? ?? 0,
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      activeDays: json['activeDays'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekNumber': weekNumber,
      'label': label,
      'pagesRead': pagesRead,
      'durationMinutes': durationMinutes,
      'activeDays': activeDays,
    };
  }
}

class MonthlyCalendarDayModel extends MonthlyCalendarDayItem {
  const MonthlyCalendarDayModel({
    required super.date,
    required super.dayNumber,
    required super.status,
    required super.durationMinutes,
    required super.pagesRead,
  });

  factory MonthlyCalendarDayModel.fromJson(Map<String, dynamic> json) {
    final dateStr = json['date'] as String? ?? '';
    return MonthlyCalendarDayModel(
      date: DateTime.tryParse(dateStr) ?? DateTime.now(),
      dayNumber: json['dayNumber'] as int? ?? 1,
      status: json['status'] as String? ?? 'upcoming',
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      pagesRead: json['pagesRead'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String().split('T').first,
      'dayNumber': dayNumber,
      'status': status,
      'durationMinutes': durationMinutes,
      'pagesRead': pagesRead,
    };
  }
}
