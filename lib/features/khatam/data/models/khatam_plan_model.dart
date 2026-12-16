import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/plan_pause.dart';
import '../../domain/entities/khatam_haid_pause.dart';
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
    super.haidPause,
    super.isFullKhatam,
    super.smartRecoveryCount = 0,
    super.lastSmartRecoveryAt,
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
    KhatamHaidPause? haidPause,
    int? targetDays,
    int? currentDay,
    int? totalPages,
    int? readPages,
    bool? isFullKhatam,
    int? smartRecoveryCount,
    DateTime? lastSmartRecoveryAt,
    bool clearLastSmartRecoveryAt = false,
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
      haidPause: haidPause ?? this.haidPause,
      isFullKhatam: isFullKhatam ?? this.isFullKhatam,
      smartRecoveryCount: smartRecoveryCount ?? this.smartRecoveryCount,
      lastSmartRecoveryAt: clearLastSmartRecoveryAt
          ? null
          : (lastSmartRecoveryAt ?? this.lastSmartRecoveryAt),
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
    KhatamHaidPause? haidPause;
    final haidRaw = json['haidPause'];
    if (haidRaw is Map<String, dynamic>) {
      final startedOn = DateTime.tryParse(
        haidRaw['startedOn'] as String? ?? '',
      );
      final expectedEndOn = DateTime.tryParse(
        haidRaw['expectedEndOn'] as String? ?? '',
      );
      if (startedOn != null && expectedEndOn != null) {
        haidPause = KhatamHaidPause(
          periodId: haidRaw['periodId'] as String? ?? '',
          startedOn: DateTime(startedOn.year, startedOn.month, startedOn.day),
          expectedEndOn: DateTime(
            expectedEndOn.year,
            expectedEndOn.month,
            expectedEndOn.day,
          ),
        );
      }
    }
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
      haidPause: haidPause,
      isFullKhatam: json['isFullKhatam'] as bool?,
      smartRecoveryCount: json['smartRecoveryCount'] as int? ?? 0,
      lastSmartRecoveryAt: lastSmartRecoveryAtStr != null
          ? DateTime.tryParse(lastSmartRecoveryAtStr)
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
      if (haidPause != null)
        'haidPause': {
          'periodId': haidPause!.periodId,
          'startedOn': KhatamPlan.dateKey(haidPause!.startedOn),
          'expectedEndOn': KhatamPlan.dateKey(haidPause!.expectedEndOn),
        },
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
    };
  }
}
