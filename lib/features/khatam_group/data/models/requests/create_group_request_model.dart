import '../../../domain/repositories/khatam_group_repository.dart';

/// DTO request buat grup (`docs/api-contract.md` §3.20.2).
///
/// `mode` selalu `"estafet"` di v1 — mode `bersama` ditunda dan server menolak
/// nilai lain dengan `422 GROUP_MODE_UNSUPPORTED`.
class CreateGroupRequestModel {
  final String name;
  final String mode;
  final String targetDate;
  final String timezone;
  final List<String> inviteUserIds;

  const CreateGroupRequestModel({
    required this.name,
    this.mode = 'estafet',
    required this.targetDate,
    this.timezone = 'UTC',
    this.inviteUserIds = const [],
  });

  factory CreateGroupRequestModel.fromDomain(CreateGroupParams params) {
    return CreateGroupRequestModel(
      name: params.name,
      mode: 'estafet',
      targetDate: params.targetDate,
      timezone: params.timezone,
      inviteUserIds: params.inviteUserIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'mode': mode,
      'targetDate': targetDate,
      'timezone': timezone,
      if (inviteUserIds.isNotEmpty) 'inviteUserIds': inviteUserIds,
    };
  }
}
