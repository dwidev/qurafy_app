import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/recent_session_item.dart';

class RecentSessionModel extends RecentSessionItem {
  const RecentSessionModel({
    required super.id,
    super.scope,
    super.planId,
    super.scheduleId,
    required super.title,
    super.dayNumber,
    required super.startedAt,
    super.endedAt,
    required super.durationSeconds,
    super.startPosition,
    super.endPosition,
    required super.pagesRead,
    required super.versesRead,
    required super.isCompleted,
    required super.durationMinutes,
  });

  factory RecentSessionModel.fromJson(Map<String, dynamic> json) {
    return RecentSessionModel(
      id: json['id'] as String,
      scope: RecentSessionScope.fromWire(json['scope']),
      planId: json['planId'] as String?,
      scheduleId: json['scheduleId'] as String?,
      title: json['title'] as String? ?? 'Sesi Tilawah',
      dayNumber: json['dayNumber'] as int?,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] != null
          ? DateTime.tryParse(json['endedAt'] as String)
          : null,
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      startPosition: json['startPosition'] != null
          ? Position.fromJson(
              json['startPosition'] as Map<String, dynamic>,
            )
          : null,
      endPosition: json['endPosition'] != null
          ? Position.fromJson(
              json['endPosition'] as Map<String, dynamic>,
            )
          : null,
      pagesRead: json['pagesRead'] as int? ?? 0,
      versesRead: json['versesRead'] as int? ?? 0,
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scope': scope.wire,
      'planId': planId,
      'scheduleId': scheduleId,
      'title': title,
      'dayNumber': dayNumber,
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt?.toIso8601String(),
      'durationSeconds': durationSeconds,
      'durationMinutes': durationMinutes,
      'startPosition': startPosition?.toJson(),
      'endPosition': endPosition?.toJson(),
      'pagesRead': pagesRead,
      'versesRead': versesRead,
      'isCompleted': isCompleted,
    };
  }
}
