import '../../../analytics/data/models/analytics_duration_model.dart';
import '../../domain/entities/weekly_activity_group.dart';

/// DTO `WeeklyBar` (`docs/api-contract.md` §3.20.14).
class KhatamWeeklyBarModel extends KhatamWeeklyBar {
  const KhatamWeeklyBarModel({
    required super.day,
    required super.date,
    required super.duration,
    required super.isToday,
  });

  factory KhatamWeeklyBarModel.fromJson(Map<String, dynamic> json) {
    return KhatamWeeklyBarModel(
      day: json['day'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      duration: AnalyticsDurationModel.fromJson(json['duration']),
      isToday: json['isToday'] as bool? ?? false,
    );
  }
}

/// DTO `WeeklyActivityGroup` (`docs/api-contract.md` §3.20.14).
class KhatamWeeklyActivityGroupModel extends KhatamWeeklyActivityGroup {
  const KhatamWeeklyActivityGroupModel({
    required super.weekRange,
    required super.totalDuration,
    required super.bars,
  });

  factory KhatamWeeklyActivityGroupModel.fromJson(Map<String, dynamic> json) {
    final rawBars = json['bars'] as List<dynamic>? ?? const [];
    return KhatamWeeklyActivityGroupModel(
      weekRange: json['weekRange'] as String? ?? '',
      totalDuration: AnalyticsDurationModel.fromJson(json['totalDuration']),
      bars: rawBars
          .whereType<Map<String, dynamic>>()
          .map(KhatamWeeklyBarModel.fromJson)
          .toList(),
    );
  }
}
