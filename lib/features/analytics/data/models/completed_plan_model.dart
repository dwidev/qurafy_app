import '../../domain/entities/completed_plan_item.dart';

class CompletedPlanModel extends CompletedPlanItem {
  const CompletedPlanModel({
    required super.id,
    required super.title,
    required super.totalDays,
    required super.totalReadingMinutes,
    required super.completedAt,
  });

  factory CompletedPlanModel.fromJson(Map<String, dynamic> json) {
    return CompletedPlanModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Khatam Plan',
      totalDays: json['totalDays'] as int? ?? 0,
      totalReadingMinutes: json['totalReadingMinutes'] as int? ?? 0,
      completedAt: DateTime.parse(json['completedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'totalDays': totalDays,
      'totalReadingMinutes': totalReadingMinutes,
      'completedAt': completedAt.toIso8601String(),
    };
  }
}
