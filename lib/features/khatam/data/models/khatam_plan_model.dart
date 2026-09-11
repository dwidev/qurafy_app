import '../../domain/entities/khatam_plan.dart';
import 'reading_position_model.dart';

class KhatamPlanModel extends KhatamPlan {
  const KhatamPlanModel({
    required super.id,
    required super.userId,
    required super.name,
    required super.startPosition,
    super.startSource = 'manual',
    required super.startDate,
    required super.targetDate,
    required super.status,
    super.completedDate,
  });

  factory KhatamPlanModel.fromJson(Map<String, dynamic> json) {
    final startPosRaw =
        json['startPosition'] ?? json['start_position'] ?? {'page': 1};
    final startPos = ReadingPositionModel.fromJson(
      startPosRaw as Map<String, dynamic>,
    );

    final startDateStr =
        json['startDate'] as String? ??
        json['start_date'] as String? ??
        DateTime.now().toIso8601String();
    final targetDateStr =
        json['targetDate'] as String? ??
        json['target_date'] as String? ??
        DateTime.now().add(const Duration(days: 30)).toIso8601String();
    final completedDateStr =
        json['completedDate'] as String? ?? json['completed_date'] as String?;

    return KhatamPlanModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? json['user_id'] as String? ?? '',
      name: json['name'] as String? ?? 'Target Khatam',
      startPosition: startPos,
      startSource:
          json['startSource'] as String? ??
          json['start_source'] as String? ??
          'manual',
      startDate: DateTime.tryParse(startDateStr) ?? DateTime.now(),
      targetDate:
          DateTime.tryParse(targetDateStr) ??
          DateTime.now().add(const Duration(days: 30)),
      status: json['status'] as String? ?? 'active',
      completedDate: completedDateStr != null
          ? DateTime.tryParse(completedDateStr)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'startPosition': (startPosition as ReadingPositionModel).toJson(),
      'startSource': startSource,
      'startDate': startDate.toIso8601String(),
      'targetDate': targetDate.toIso8601String(),
      'status': status,
      if (completedDate != null)
        'completedDate': completedDate!.toIso8601String(),
    };
  }
}
