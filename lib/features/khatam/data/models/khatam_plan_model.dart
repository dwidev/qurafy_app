import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/reading_position.dart';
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

  @override
  KhatamPlanModel copyWith({
    String? id,
    String? userId,
    String? name,
    ReadingPosition? startPosition,
    String? startSource,
    DateTime? startDate,
    DateTime? targetDate,
    String? status,
    DateTime? completedDate,
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
  }) {
    return KhatamPlanModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      startPosition:
          (startPosition is ReadingPositionModel
                  ? startPosition
                  : startPosition != null
                  ? ReadingPositionModel(
                      page: startPosition.page,
                      surah: startPosition.surah,
                      verse: startPosition.verse,
                      juz: startPosition.juz,
                      surahName: startPosition.surahName,
                    )
                  : this.startPosition)
              as ReadingPositionModel,
      startSource: startSource ?? this.startSource,
      startDate: startDate ?? this.startDate,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      completedDate: completedDate ?? this.completedDate,
    );
  }

  factory KhatamPlanModel.fromJson(Map<String, dynamic> json) {
    final startPosRaw = json['startPosition'] ?? {'page': 1};
    final startPos = ReadingPositionModel.fromJson(
      startPosRaw as Map<String, dynamic>,
    );

    final startDateStr =
        json['startDate'] as String? ?? DateTime.now().toIso8601String();
    final targetDateStr =
        json['targetDate'] as String? ??
        DateTime.now().add(const Duration(days: 30)).toIso8601String();
    final completedDateStr = json['completedDate'] as String?;

    return KhatamPlanModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      name: json['name'] as String? ?? 'Target Khatam',
      startPosition: startPos,
      startSource: json['startSource'] as String? ?? 'manual',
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
    final completed = completedDate;
    final pos = startPosition is ReadingPositionModel
        ? startPosition as ReadingPositionModel
        : ReadingPositionModel(
            page: startPosition.page,
            surah: startPosition.surah,
            verse: startPosition.verse,
            juz: startPosition.juz,
            surahName: startPosition.surahName,
          );

    return {
      'id': id,
      'userId': userId,
      'name': name,
      'startPosition': pos.toJson(),
      'startSource': startSource,
      'startDate': startDate.toIso8601String(),
      'targetDate': targetDate.toIso8601String(),
      'status': status,
      if (completed != null) 'completedDate': completed.toIso8601String(),
    };
  }
}
