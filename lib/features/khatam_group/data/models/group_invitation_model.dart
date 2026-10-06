import '../../domain/entities/group_invitation.dart';
import '../../domain/entities/khatam_group.dart';

/// DTO `GroupInvitation` — undangan pending (`docs/api-contract.md` §3.20.19).
class GroupInvitationModel extends GroupInvitation {
  const GroupInvitationModel({
    required super.groupId,
    required super.groupName,
    required super.mode,
    required super.targetDate,
    required super.hostId,
    required super.hostName,
    required super.invitedAt,
    required super.expiresAt,
  });

  factory GroupInvitationModel.fromJson(Map<String, dynamic> json) {
    return GroupInvitationModel(
      groupId: json['groupId'] as String? ?? '',
      groupName: json['groupName'] as String? ?? '',
      mode: KhatamGroupMode.fromWire(json['mode'] as String?),
      targetDate:
          DateTime.tryParse(json['targetDate'] as String? ?? '') ??
          DateTime.now(),
      hostId: json['hostId'] as String? ?? '',
      hostName: json['hostName'] as String? ?? '',
      invitedAt:
          DateTime.tryParse(json['invitedAt'] as String? ?? '') ??
          DateTime.now(),
      expiresAt:
          DateTime.tryParse(json['expiresAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'groupName': groupName,
      'mode': mode.wireValue,
      'targetDate': _formatDate(targetDate),
      'hostId': hostId,
      'hostName': hostName,
      'invitedAt': invitedAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
    };
  }
}

String _formatDate(DateTime d) {
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}
