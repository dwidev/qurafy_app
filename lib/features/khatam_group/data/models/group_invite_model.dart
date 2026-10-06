import '../../domain/entities/group_invite.dart';

/// DTO info undangan grup (`docs/api-contract.md` §3.20.7).
class GroupInviteModel extends GroupInvite {
  const GroupInviteModel({
    required super.code,
    required super.inviteLink,
    required super.isClosed,
    super.closedAt,
    super.validUntil,
  });

  factory GroupInviteModel.fromJson(Map<String, dynamic> json) {
    return GroupInviteModel(
      code: json['code'] as String? ?? '',
      inviteLink: json['inviteLink'] as String? ?? '',
      isClosed: json['isClosed'] as bool? ?? false,
      closedAt: _parse(json['closedAt']),
      validUntil: _parse(json['validUntil']),
    );
  }

  static DateTime? _parse(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;
}
