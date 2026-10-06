import '../../domain/entities/khatam_group_member.dart';

/// DTO `GroupMember` (`docs/api-contract.md` §3.20.0).
///
/// `progressPercent` bermakna penuh bila `hasConsent:true`. Bila `false`, server
/// **biasanya** mengirim `null` — tapi host dikecualikan: server boleh mengirim
/// angka sungguhan untuk host. Karena itu DTO **tidak** memaksa-nol; ia percaya
/// apa yang dikirim server, dan entity-lah yang menggerbangi tampilan lewat
/// `visibleProgress(viewerIsHost:)`.
class GroupMemberModel extends KhatamGroupMember {
  const GroupMemberModel({
    required super.id,
    required super.name,
    required super.isHost,
    required super.isMe,
    required super.hasConsent,
    super.progressPercent,
  });

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      isHost: json['isHost'] as bool? ?? false,
      isMe: json['isMe'] as bool? ?? false,
      hasConsent: json['hasConsent'] as bool? ?? false,
      // Simpan APA ADANYA: server yang berwenang memutuskan siapa boleh melihat
      // angka (host dikecualikan). Jangan menormalkan `null` → `0`, dan jangan
      // membuang angka yang sengaja dikirim server untuk host.
      progressPercent: (json['progressPercent'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'isHost': isHost,
      'isMe': isMe,
      'hasConsent': hasConsent,
      'progressPercent': progressPercent,
    };
  }
}
