import '../../domain/entities/weekly_activity_group.dart';

/// DTO `WeeklyBar` (`docs/api-contract.md` §3.20.14).
class KhatamWeeklyBarModel extends KhatamWeeklyBar {
  const KhatamWeeklyBarModel({
    required super.day,
    required super.date,
    required super.durationMinutes,
    required super.isToday,
  });

  factory KhatamWeeklyBarModel.fromJson(Map<String, dynamic> json) {
    return KhatamWeeklyBarModel(
      day: json['day'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      isToday: json['isToday'] as bool? ?? false,
    );
  }
}

/// DTO `WeeklyActivityGroup` (`docs/api-contract.md` §3.20.14).
class KhatamWeeklyActivityGroupModel extends KhatamWeeklyActivityGroup {
  const KhatamWeeklyActivityGroupModel({
    required super.weekRange,
    required super.totalDurationMinutes,
    required super.bars,
  });

  factory KhatamWeeklyActivityGroupModel.fromJson(Map<String, dynamic> json) {
    final rawBars = json['bars'] as List<dynamic>? ?? const [];
    return KhatamWeeklyActivityGroupModel(
      weekRange: json['weekRange'] as String? ?? '',
      totalDurationMinutes: json['totalDurationMinutes'] as int? ?? 0,
      bars: rawBars
          .whereType<Map<String, dynamic>>()
          .map(KhatamWeeklyBarModel.fromJson)
          .toList(),
    );
  }
}
