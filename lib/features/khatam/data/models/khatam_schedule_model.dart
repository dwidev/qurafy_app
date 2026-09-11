import '../../domain/entities/khatam_schedule.dart';
import 'reading_position_model.dart';

class KhatamScheduleModel extends KhatamSchedule {
  const KhatamScheduleModel({
    required super.id,
    required super.planId,
    required super.dayNumber,
    required super.scheduledDate,
    required super.startPosition,
    required super.endPosition,
    super.status,
    super.verseCount,
    super.estimatedReading,
  });

  factory KhatamScheduleModel.fromJson(Map<String, dynamic> json) {
    final startPosRaw =
        json['startPosition'] ?? json['start_position'] ?? {'page': 1};
    final endPosRaw =
        json['endPosition'] ?? json['end_position'] ?? {'page': 1};

    final startPos = ReadingPositionModel.fromJson(
      startPosRaw as Map<String, dynamic>,
    );
    final endPos = ReadingPositionModel.fromJson(
      endPosRaw as Map<String, dynamic>,
    );

    final dateStr =
        json['scheduledDate'] as String? ??
        json['scheduled_date'] as String? ??
        DateTime.now().toIso8601String();

    return KhatamScheduleModel(
      id: json['id'] as String? ?? '',
      planId: json['planId'] as String? ?? json['plan_id'] as String? ?? '',
      dayNumber: json['dayNumber'] as int? ?? json['day_number'] as int? ?? 1,
      scheduledDate: DateTime.tryParse(dateStr) ?? DateTime.now(),
      startPosition: startPos,
      endPosition: endPos,
      status: json['status'] as String?,
      verseCount: json['verseCount'] as int? ?? json['verse_count'] as int?,
      estimatedReading:
          json['estimatedReading'] as String? ??
          json['estimated_reading'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'planId': planId,
      'dayNumber': dayNumber,
      'scheduledDate': scheduledDate.toIso8601String(),
      'startPosition': (startPosition as ReadingPositionModel).toJson(),
      'endPosition': (endPosition as ReadingPositionModel).toJson(),
      if (status != null) 'status': status,
      if (verseCount != null) 'verseCount': verseCount,
      if (estimatedReading != null) 'estimatedReading': estimatedReading,
    };
  }
}
