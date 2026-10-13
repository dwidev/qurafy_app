import '../../domain/entities/group_session_created_result.dart';
import 'khatam_group_reading_session_model.dart';
import 'relay_slot_model.dart';

/// DTO hasil `POST /groups/{id}/sessions` (`docs/api-contract.md` §3.20.20).
class GroupSessionCreatedResultModel extends GroupSessionCreatedResult {
  const GroupSessionCreatedResultModel({
    required super.session,
    required super.slot,
    required super.collectiveProgressPercent,
    super.myProgressPercent,
  });

  factory GroupSessionCreatedResultModel.fromJson(Map<String, dynamic> json) {
    return GroupSessionCreatedResultModel(
      session: KhatamGroupReadingSessionModel.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
      slot: RelaySlotModel.fromJson(json['slot'] as Map<String, dynamic>),
      collectiveProgressPercent: json['collectiveProgressPercent'] as int? ?? 0,
      myProgressPercent: json['myProgressPercent'] as int?,
    );
  }
}
