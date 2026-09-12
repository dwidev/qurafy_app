import '../../domain/entities/khatam_progress.dart';

class KhatamProgressModel extends KhatamProgress {
  const KhatamProgressModel({
    required super.dayNumber,
    required super.totalDays,
    required super.percentCompleted,
    required super.daysRemaining,
    required super.streak,
    required super.exactDaysDone,
  });

  factory KhatamProgressModel.fromJson(Map<String, dynamic> json) {
    return KhatamProgressModel(
      dayNumber: json['dayNumber'] as int,
      totalDays: json['totalDays'] as int,
      percentCompleted: json['percentCompleted'] as int? ?? 0,
      daysRemaining: json['daysRemaining'] as int,
      streak: json['streak'] as int,
      exactDaysDone: json['exactDaysDone'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dayNumber': dayNumber,
      'totalDays': totalDays,
      'percentCompleted': percentCompleted,
      'daysRemaining': daysRemaining,
      'streak': streak,
      'exactDaysDone': exactDaysDone,
    };
  }

  factory KhatamProgressModel.fromEntity(KhatamProgress entity) {
    return KhatamProgressModel(
      dayNumber: entity.dayNumber,
      totalDays: entity.totalDays,
      percentCompleted: entity.percentCompleted,
      daysRemaining: entity.daysRemaining,
      streak: entity.streak,
      exactDaysDone: entity.exactDaysDone,
    );
  }
}
