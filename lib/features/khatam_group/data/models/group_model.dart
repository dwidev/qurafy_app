import '../../domain/entities/khatam_group.dart';
import 'group_member_model.dart';

/// DTO `Group` (`docs/api-contract.md` §3.20.0).
class GroupModel extends KhatamGroup {
  const GroupModel({
    required super.id,
    required super.name,
    required super.mode,
    required super.targetDate,
    super.startDate,
    super.status,
    required super.memberCount,
    required super.collectiveProgressPercent,
    super.isArchived,
    super.isHost,
    super.isStarted,
    super.isStartLocked,
    super.members,
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    final membersRaw = json['members'] as List<dynamic>? ?? const [];
    final targetDateStr = json['targetDate'] as String?;
    final startDateStr = json['startDate'] as String?;

    return GroupModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      mode: KhatamGroupMode.fromWire(json['mode'] as String?),
      targetDate: DateTime.tryParse(targetDateStr ?? '') ?? DateTime.now(),
      startDate: startDateStr == null || startDateStr.isEmpty
          ? null
          : DateTime.tryParse(startDateStr),
      memberCount: json['memberCount'] as int? ?? 0,
      collectiveProgressPercent:
          (json['collectiveProgressPercent'] as num?)?.toInt() ?? 0,
      status: KhatamGroupStatus.fromWire(json['status'] as String?),
      isArchived: json['isArchived'] as bool? ?? false,
      isHost: json['isHost'] as bool? ?? false,
      isStarted: json['isStarted'] as bool? ?? true,
      isStartLocked: json['isStartLocked'] as bool? ?? false,
      members: membersRaw
          .whereType<Map<String, dynamic>>()
          .map(GroupMemberModel.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mode': mode.wireValue,
      'targetDate': _formatDate(targetDate),
      if (startDate != null) 'startDate': _formatDate(startDate!),
      'memberCount': memberCount,
      'collectiveProgressPercent': collectiveProgressPercent,
      'status': status.wireValue,
      'isArchived': isArchived,
      'isHost': isHost,
      'isStarted': isStarted,
      'isStartLocked': isStartLocked,
      'members': members
          .map(
            (m) => m is GroupMemberModel
                ? m.toJson()
                : GroupMemberModel(
                    id: m.id,
                    name: m.name,
                    image: m.image,
                    isHost: m.isHost,
                    isMe: m.isMe,
                    hasConsent: m.hasConsent,
                    progressPercent: m.progressPercent,
                    membershipStatus: m.membershipStatus,
                  ).toJson(),
          )
          .toList(),
    };
  }
}

String _formatDate(DateTime d) {
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}
