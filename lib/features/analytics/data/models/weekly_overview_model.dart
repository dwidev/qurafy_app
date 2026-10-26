import '../../domain/entities/weekly_overview.dart';
import 'analytics_duration_model.dart';

class WeeklyOverviewModel extends WeeklyOverview {
  const WeeklyOverviewModel({
    required super.weekRange,
    required super.totalDuration,
    required super.totalPagesRead,
    required super.dailyTargetMinutes,
    required super.bars,
  });

  factory WeeklyOverviewModel.fromJson(Map<String, dynamic> json) {
    return WeeklyOverviewModel(
      weekRange: json['weekRange'] as String? ?? '',
      totalDuration: AnalyticsDurationModel.fromJson(json['totalDuration']),
      totalPagesRead: json['totalPagesRead'] as int? ?? 0,
      dailyTargetMinutes: json['dailyTargetMinutes'] as int? ?? 0,
      bars: (json['bars'] as List<dynamic>? ?? [])
          .map((e) => WeeklyBarModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekRange': weekRange,
      'totalDuration': (totalDuration as AnalyticsDurationModel).toJson(),
      'totalPagesRead': totalPagesRead,
      'dailyTargetMinutes': dailyTargetMinutes,
      'bars': bars.map((e) => (e as WeeklyBarModel).toJson()).toList(),
    };
  }
}

class WeeklyBarModel extends WeeklyBarItem {
  const WeeklyBarModel({
    required super.day,
    required super.date,
    required super.duration,
    super.groupDuration = const AnalyticsDurationModel(
      seconds: 0,
      minutes: 0,
      hours: 0,
    ),
    required super.pagesRead,
    super.groupPagesRead,
    required super.isTargetMet,
    required super.isToday,
  });

  factory WeeklyBarModel.fromJson(Map<String, dynamic> json) {
    final dateStr = json['date'] as String? ?? '';
    return WeeklyBarModel(
      day: json['day'] as String? ?? '',
      date: DateTime.tryParse(dateStr) ?? DateTime.now(),
      duration: AnalyticsDurationModel.fromJson(json['duration']),
      groupDuration: AnalyticsDurationModel.fromJson(json['groupDuration']),
      pagesRead: json['pagesRead'] as int? ?? 0,
      groupPagesRead: json['groupPagesRead'] as int? ?? 0,
      isTargetMet: json['isTargetMet'] as bool? ?? false,
      isToday: json['isToday'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'date': date.toIso8601String().split('T').first,
      'duration': (duration as AnalyticsDurationModel).toJson(),
      'groupDuration': (groupDuration as AnalyticsDurationModel).toJson(),
      'pagesRead': pagesRead,
      'groupPagesRead': groupPagesRead,
      'isTargetMet': isTargetMet,
      'isToday': isToday,
    };
  }
}
