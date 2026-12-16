import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_excluded_range.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/plan_pause.dart';
import 'plan_pause_model.dart';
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
    super.isPaused = false,
    super.pausedUntil,
    super.pauses = const [],
    super.isFullKhatam,
    super.smartRecoveryCount = 0,
    super.lastSmartRecoveryAt,
    super.excludedDays = const [],
    super.excludedRanges = const [],
  });

  @override
  KhatamPlanModel copyWith({
    String? id,
    String? userId,
    String? name,
    Position? startPosition,
    String? startSource,
    DateTime? startDate,
    DateTime? targetDate,
    String? status,
    DateTime? completedDate,
    bool? isPaused,
    DateTime? pausedUntil,
    List<PlanPause>? pauses,
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
    bool? isFullKhatam,
    int? smartRecoveryCount,
    DateTime? lastSmartRecoveryAt,
    bool clearLastSmartRecoveryAt = false,
    List<String>? excludedDays,
    List<KhatamExcludedRange>? excludedRanges,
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
                      surahNameId: startPosition.surahNameId,
                      surahNameArabic: startPosition.surahNameArabic,
                    )
                  : this.startPosition)
              as ReadingPositionModel,
      startSource: startSource ?? this.startSource,
      startDate: startDate ?? this.startDate,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      completedDate: completedDate ?? this.completedDate,
      isPaused: isPaused ?? this.isPaused,
      pausedUntil: pausedUntil ?? this.pausedUntil,
      pauses: pauses ?? this.pauses,
      isFullKhatam: isFullKhatam ?? this.isFullKhatam,
      smartRecoveryCount: smartRecoveryCount ?? this.smartRecoveryCount,
      lastSmartRecoveryAt: clearLastSmartRecoveryAt
          ? null
          : (lastSmartRecoveryAt ?? this.lastSmartRecoveryAt),
      excludedDays: excludedDays ?? this.excludedDays,
      excludedRanges: excludedRanges ?? this.excludedRanges,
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
    final pausedUntilStr = json['pausedUntil'] as String?;
    final lastSmartRecoveryAtStr = json['lastSmartRecoveryAt'] as String?;
    final pausesRaw = json['pauses'] as List<dynamic>? ?? const [];
    final excludedDays = (json['excludedDays'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList();
    final excludedRanges =
        (json['excludedRanges'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((raw) {
              final start = DateTime.tryParse(
                raw['startDate'] as String? ?? '',
              );
              final end = DateTime.tryParse(raw['endDate'] as String? ?? '');
              if (start == null || end == null) return null;
              return KhatamExcludedRange(
                id: raw['id'] as String? ?? '',
                startDate: start,
                endDate: end,
              );
            })
            .whereType<KhatamExcludedRange>()
            .toList();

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
      isPaused: json['isPaused'] as bool? ?? false,
      pausedUntil: pausedUntilStr != null
          ? DateTime.tryParse(pausedUntilStr)
          : null,
      pauses: pausesRaw
          .whereType<Map<String, dynamic>>()
          .map(PlanPauseModel.fromJson)
          .toList(),
      isFullKhatam: json['isFullKhatam'] as bool?,
      smartRecoveryCount: json['smartRecoveryCount'] as int? ?? 0,
      lastSmartRecoveryAt: lastSmartRecoveryAtStr != null
          ? DateTime.tryParse(lastSmartRecoveryAtStr)
          : null,
      excludedDays: excludedDays,
      excludedRanges: excludedRanges,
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
            surahNameId: startPosition.surahNameId,
            surahNameArabic: startPosition.surahNameArabic,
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
      'isPaused': isPaused,
      if (pausedUntil != null) 'pausedUntil': pausedUntil!.toIso8601String(),
      'pauses': pauses
          .map(
            (pause) => pause is PlanPauseModel
                ? pause.toJson()
                : PlanPauseModel(
                    sequence: pause.sequence,
                    startDate: pause.startDate,
                    endDate: pause.endDate,
                    shiftDays: pause.shiftDays,
                    reasonCode: pause.reasonCode,
                    reasonNote: pause.reasonNote,
                  ).toJson(),
          )
          .toList(),
      'excludedDays': excludedDays,
      'excludedRanges': [
        for (final range in excludedRanges)
          {
            'id': range.id,
            'startDate': KhatamPlan.dateKey(range.startDate),
            'endDate': KhatamPlan.dateKey(range.endDate),
          },
      ],
    };
  }
}
