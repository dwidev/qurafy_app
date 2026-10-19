import '../../domain/entities/completed_plan_item.dart';
import 'analytics_duration_model.dart';

class CompletedPlanModel extends CompletedPlanItem {
  const CompletedPlanModel({
    required super.id,
    required super.title,
    required super.totalDays,
    required super.totalReading,
    required super.completedAt,
  });

  factory CompletedPlanModel.fromJson(Map<String, dynamic> json) {
    return CompletedPlanModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Khatam Plan',
      totalDays: json['totalDays'] as int? ?? 0,
      totalReading: AnalyticsDurationModel.fromJson(json['totalReading']),
      completedAt: DateTime.parse(json['completedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'totalDays': totalDays,
      'totalReading': (totalReading as AnalyticsDurationModel).toJson(),
      'completedAt': completedAt.toIso8601String(),
    };
  }
}
