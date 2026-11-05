import '../../domain/entities/monthly_overview.dart';
import 'analytics_duration_model.dart';

class MonthlyOverviewModel extends MonthlyOverview {
  const MonthlyOverviewModel({
    required super.month,
    required super.year,
    required super.monthLabel,
    required super.totalDuration,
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
      totalDuration: AnalyticsDurationModel.fromJson(json['totalDuration']),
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
      'totalDuration': (totalDuration as AnalyticsDurationModel).toJson(),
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
    required super.duration,
    required super.activeDays,
  });

  factory MonthlyWeekBreakdownModel.fromJson(Map<String, dynamic> json) {
    return MonthlyWeekBreakdownModel(
      weekNumber: json['weekNumber'] as int? ?? 1,
      label: json['label'] as String? ?? '',
      pagesRead: json['pagesRead'] as int? ?? 0,
      duration: AnalyticsDurationModel.fromJson(json['duration']),
      activeDays: json['activeDays'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekNumber': weekNumber,
      'label': label,
      'pagesRead': pagesRead,
      'duration': (duration as AnalyticsDurationModel).toJson(),
      'activeDays': activeDays,
    };
  }
}

class MonthlyCalendarDayModel extends MonthlyCalendarDayItem {
  const MonthlyCalendarDayModel({
    required super.date,
    required super.dayNumber,
    required super.status,
    required super.duration,
    super.groupDuration = const AnalyticsDurationModel(
      seconds: 0,
      minutes: 0,
      hours: 0,
    ),
    required super.pagesRead,
    super.groupPagesRead,
  });

  factory MonthlyCalendarDayModel.fromJson(Map<String, dynamic> json) {
    final dateStr = json['date'] as String? ?? '';
    return MonthlyCalendarDayModel(
      date: DateTime.tryParse(dateStr) ?? DateTime.now(),
      dayNumber: json['dayNumber'] as int? ?? 1,
      status: json['status'] as String? ?? 'upcoming',
      duration: AnalyticsDurationModel.fromJson(json['duration']),
      groupDuration: AnalyticsDurationModel.fromJson(json['groupDuration']),
      pagesRead: json['pagesRead'] as int? ?? 0,
      groupPagesRead: json['groupPagesRead'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String().split('T').first,
      'dayNumber': dayNumber,
      'status': status,
      'duration': (duration as AnalyticsDurationModel).toJson(),
      'groupDuration': (groupDuration as AnalyticsDurationModel).toJson(),
      'pagesRead': pagesRead,
      'groupPagesRead': groupPagesRead,
    };
  }
}
