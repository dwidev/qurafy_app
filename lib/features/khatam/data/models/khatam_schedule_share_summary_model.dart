import '../../domain/entities/khatam_schedule_share_summary.dart';
import 'reading_position_model.dart';
import 'reading_session_model.dart';

/// DTO `GET /tracker/khatam/schedules/:id/share` (`docs/api-contract.md`
/// §3.19). Bentuk wire-nya sama dengan satu jadwal, hanya tanpa `id` dan dengan
/// nama `scheduleId`.
class KhatamScheduleShareSummaryModel extends KhatamScheduleShareSummary {
  const KhatamScheduleShareSummaryModel({
    required super.dayNumber,
    required super.startPosition,
    required super.endPosition,
    required super.sourceName,
    super.lastReadPosition,
    super.totalDurationMinutes,
    super.isCompleted,
  });

  factory KhatamScheduleShareSummaryModel.fromJson(Map<String, dynamic> json) {
    final startPosition = json['startPosition'] is Map<String, dynamic>
        ? ReadingPositionModel.fromJson(
            json['startPosition'] as Map<String, dynamic>,
          )
        : const ReadingPositionModel.onlyPage(1);

    final endPosition = json['endPosition'] is Map<String, dynamic>
        ? ReadingPositionModel.fromJson(
            json['endPosition'] as Map<String, dynamic>,
          )
        : startPosition;

    final rawSummary = json['sessionSummary'];
    final sessionSummary = rawSummary is Map<String, dynamic>
        ? SessionSummaryModel.fromJson(rawSummary)
        : null;

    return KhatamScheduleShareSummaryModel(
      sourceName: json['planName'] as String? ?? "",
      dayNumber: json['dayNumber'] as int? ?? 0,
      startPosition: startPosition,
      endPosition: endPosition,
      lastReadPosition: sessionSummary?.lastReadPosition,
      totalDurationMinutes: sessionSummary?.totalDurationMinutes,
      isCompleted: json['status'] == 'completed',
    );
  }
}
