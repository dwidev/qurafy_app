import '../../domain/entities/daily_stat_item.dart';

class DailyStatModel extends DailyStatItem {
  const DailyStatModel({
    required super.date,
    required super.durationSeconds,
    required super.pagesRead,
    required super.versesRead,
    required super.sessionCount,
    required super.isTargetMet,
  });

  factory DailyStatModel.fromJson(Map<String, dynamic> json) {
    return DailyStatModel(
      date: DateTime.parse(json['date'] as String),
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      pagesRead: json['pagesRead'] as int? ?? 0,
      versesRead: json['versesRead'] as int? ?? 0,
      sessionCount: json['sessionCount'] as int? ?? 0,
      isTargetMet: json['isTargetMet'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String().split('T').first,
      'durationSeconds': durationSeconds,
      'pagesRead': pagesRead,
      'versesRead': versesRead,
      'sessionCount': sessionCount,
      'isTargetMet': isTargetMet,
    };
  }
}
