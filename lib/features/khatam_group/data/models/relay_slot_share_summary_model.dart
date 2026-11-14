import '../../../khatam/domain/entities/khatam_schedule_share_summary.dart';
import '../../../khatam_group/domain/entities/khatam_relay_slot.dart';
import '../../../quran/domain/entities/position.dart';
import 'relay_slot_model.dart';

/// DTO `GET /groups/:groupId/relay-slots/:slotId/share`
/// (`docs/api-contract.md` §3.20.23).
///
/// Wire-nya memakai `slotId`/`start`/`end`, jadi dipetakan ke
/// [RelaySlotModel] lebih dulu agar aturan parsing posisi & ringkasan sesi
/// tidak disalin ulang.
class RelaySlotShareSummaryModel extends KhatamScheduleShareSummary {
  const RelaySlotShareSummaryModel({
    required super.dayNumber,
    required super.startPosition,
    required super.endPosition,
    required super.sourceName,
    super.lastReadPosition,
    super.totalDurationMinutes,
    super.isCompleted,
  });

  static const _emptyPosition = Position(
    page: 0,
    surah: 0,
    verse: 0,
    juz: 0,
    surahNameId: '',
    surahNameArabic: '',
  );

  factory RelaySlotShareSummaryModel.fromJson(Map<String, dynamic> json) {
    final slot = RelaySlotModel.fromJson({
      ...json,
      'id': json['slotId'] ?? json['id'],
    });

    return RelaySlotShareSummaryModel(
      sourceName: json['groupName'] as String? ?? "",
      dayNumber: slot.dayNumber,
      startPosition: slot.start ?? _emptyPosition,
      endPosition: slot.end ?? slot.start ?? _emptyPosition,
      lastReadPosition: slot.sessionSummary?.lastReadPosition,
      totalDurationMinutes: slot.sessionSummary?.totalDurationMinutes,
      isCompleted: slot.status == RelayStatus.done,
    );
  }
}
