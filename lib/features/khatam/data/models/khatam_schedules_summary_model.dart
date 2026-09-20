import '../../domain/entities/khatam_schedules_summary.dart';

class KhatamSchedulesSummaryModel extends KhatamSchedulesSummary {
  const KhatamSchedulesSummaryModel({
    required super.total,
    required super.upcoming,
    required super.completed,
  });

  factory KhatamSchedulesSummaryModel.fromJson(Map<String, dynamic> json) {
    return KhatamSchedulesSummaryModel(
      total: json['total'] as int? ?? 0,
      upcoming: json['upcoming'] as int? ?? 0,
      completed: json['completed'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'total': total, 'upcoming': upcoming, 'completed': completed};
  }
}
