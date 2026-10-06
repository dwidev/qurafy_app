import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../../domain/repositories/khatam_group_repository.dart';
import 'group_member_model.dart';
import 'group_model.dart';
import 'relay_slot_model.dart';

/// DTO detail grup (`docs/api-contract.md` §3.20.3).
class GroupDetailModel extends GroupDetail {
  const GroupDetailModel({
    required super.group,
    required super.members,
    required super.relaySlots,
    required super.openRelaySlots,
    required super.openRelayCount,
  });

  

  factory GroupDetailModel.fromJson(Map<String, dynamic> json) {
    final groupJson = json['group'] as Map<String, dynamic>;
    return GroupDetailModel(
      group: GroupModel.fromJson(groupJson),
      // Roster kini bersarang di `data.group.members` (§3.20.3). Fallback ke
      // `data.members` top-level dipertahankan agar fixture lama tetap jalan.
      members: _members(groupJson['members'] ?? json['members']),
      relaySlots: _slots(json['relaySlots']),
      openRelaySlots: _slots(json['openRelaySlots']),
      openRelayCount: json['openRelayCount'] as int? ?? 0,
    );
  }

  static List<KhatamGroupMember> _members(Object? raw) {
    final list = raw as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(GroupMemberModel.fromJson)
        .toList();
  }

  static List<KhatamRelaySlot> _slots(Object? raw) {
    final list = raw as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(RelaySlotModel.fromJson)
        .toList();
  }
}
