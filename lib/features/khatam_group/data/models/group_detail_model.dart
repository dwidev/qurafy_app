import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../../domain/repositories/khatam_group_repository.dart';
import 'group_member_model.dart';
import 'group_model.dart';
import 'relay_slot_model.dart';

/// DTO detail grup (`docs/api-contract.md` §3.20.3).
///
/// Detail **tidak** lagi mengirim `openRelaySlots` — hanya `openRelayCount`.
/// Ia **selalu** menyertakan `mySlot` (objek `RelaySlot` atau `null`).
class GroupDetailModel extends GroupDetail {
  const GroupDetailModel({
    required super.group,
    required super.members,
    required super.relaySlots,
    required super.openRelayCount,
    super.canRegenerateRelay,
    super.mySlot,
    super.mySlots,
  });

  factory GroupDetailModel.fromJson(Map<String, dynamic> json) {
    final groupJson = json['group'] as Map<String, dynamic>;
    return GroupDetailModel(
      group: GroupModel.fromJson(groupJson),
      // Roster kini bersarang di `data.group.members` (§3.20.3). Fallback ke
      // `data.members` top-level dipertahankan agar fixture lama tetap jalan.
      members: _members(groupJson['members'] ?? json['members']),
      relaySlots: _slots(json['relaySlots']),
      openRelayCount: json['openRelayCount'] as int? ?? 0,
      // `canRegenerateRelay` (§3.20.3) — satu-satunya sumber tampil/sembunyinya
      // tombol "Susun ulang". Bawaan `false`: lebih aman menyembunyikan tombol
      // daripada menampilkan yang bisa jadi no-op.
      canRegenerateRelay: json['canRegenerateRelay'] as bool? ?? false,
      // `mySlot` selalu hadir (§3.20.3); `null` = pemanggil tanpa giliran
      // mendatang. Jangan menormalkan ke objek karangan.
      mySlot: _slot(json['mySlot']),
      // Array `mySlots` (§3.20.3) — sumber tumpukan kartu "Giliranku".
      mySlots: _slots(json['mySlots']),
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

  static KhatamRelaySlot? _slot(Object? raw) => raw is Map<String, dynamic>
      ? RelaySlotModel.fromJson(raw)
      : null;
}
