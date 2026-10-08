import '../../domain/entities/weekly_overview.dart';

class WeeklyOverviewModel extends WeeklyOverview {
  const WeeklyOverviewModel({
    required super.weekRange,
    required super.totalDurationSeconds,
    required super.totalPagesRead,
    required super.dailyTargetMinutes,
    required super.bars,
  });

  factory WeeklyOverviewModel.fromJson(Map<String, dynamic> json) {
    return WeeklyOverviewModel(
      weekRange: json['weekRange'] as String? ?? '',
      totalDurationSeconds: json['totalDurationSeconds'] as int? ?? 0,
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
      'totalDurationSeconds': totalDurationSeconds,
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
    required super.durationMinutes,
    required super.pagesRead,
    required super.isTargetMet,
    required super.isToday,
    super.groupDurationMinutes,
    super.groupPagesRead,
  });

  factory WeeklyBarModel.fromJson(Map<String, dynamic> json) {
    final dateStr = json['date'] as String? ?? '';
    return WeeklyBarModel(
      day: json['day'] as String? ?? '',
      date: DateTime.tryParse(dateStr) ?? DateTime.now(),
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      pagesRead: json['pagesRead'] as int? ?? 0,
      groupDurationMinutes: json['groupDurationMinutes'] as int? ?? 0,
      groupPagesRead: json['groupPagesRead'] as int? ?? 0,
      isTargetMet: json['isTargetMet'] as bool? ?? false,
      isToday: json['isToday'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'date': date.toIso8601String().split('T').first,
      'durationMinutes': durationMinutes,
      'pagesRead': pagesRead,
      'groupDurationMinutes': groupDurationMinutes,
      'groupPagesRead': groupPagesRead,
      'isTargetMet': isTargetMet,
      'isToday': isToday,
    };
  }
}
