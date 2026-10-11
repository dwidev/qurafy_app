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
    super.image,
    required super.isHost,
    required super.isMe,
    required super.hasConsent,
    super.progressPercent,
    super.membershipStatus,
  });

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      // `null` sah: pengguna belum punya foto → avatar inisial (§3.20.0).
      image: json['image'] as String?,
      isHost: json['isHost'] as bool? ?? false,
      isMe: json['isMe'] as bool? ?? false,
      // Bawaan TAMPIL (`true`) per kontrak §3.20.0 — anggota dapat
      // menyembunyikannya kemudian.
      hasConsent: json['hasConsent'] as bool? ?? true,
      // Simpan APA ADANYA: server yang berwenang memutuskan siapa boleh melihat
      // angka (host dikecualikan). Jangan menormalkan `null` → `0`, dan jangan
      // membuang angka yang sengaja dikirim server untuk host.
      progressPercent: (json['progressPercent'] as num?)?.toInt(),
      membershipStatus: GroupMemberStatus.fromWire(
        json['membershipStatus'] as String?,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'isHost': isHost,
      'isMe': isMe,
      'hasConsent': hasConsent,
      'progressPercent': progressPercent,
      'membershipStatus': membershipStatus.wireValue,
    };
  }
}
