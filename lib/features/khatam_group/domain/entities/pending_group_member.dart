import 'package:equatable/equatable.dart';

/// Anggota yang **belum menerima undangan** (belum ACC), seperti yang dikirim
/// server pada error `409 GROUP_MEMBERS_PENDING` saat host menekan Start
/// (`docs/api-contract.md` §3.20.5).
///
/// Bentuknya sengaja ramping (`userId`, `name`, `image`) — berbeda dari
/// [KhatamGroupMember] yang membawa progres/consent. Payload ini adalah
/// **sumber kebenaran** soal siapa yang masih pending: roster lokal bisa jadi
/// basi (status ACC tidak realtime), jadi daftar inilah yang dipakai untuk
/// merapikan ulang `members` tanpa memanggil ulang Detail.
class PendingGroupMember extends Equatable {
  final String userId;
  final String name;

  /// URL foto profil, atau `null` bila tak ada.
  final String? image;

  const PendingGroupMember({
    required this.userId,
    required this.name,
    this.image,
  });

  /// Memetakan satu entri `data.pendingMembers` wire. Entri tanpa `userId`
  /// diabaikan oleh pemanggil (mengembalikan `null`).
  static PendingGroupMember? fromWire(Map<String, dynamic> json) {
    final userId = json['userId'] as String?;
    if (userId == null || userId.isEmpty) return null;
    return PendingGroupMember(
      userId: userId,
      name: (json['name'] as String?) ?? '',
      image: json['image'] as String?,
    );
  }

  /// Mengurai `data.pendingMembers` menjadi daftar. Toleran terhadap bentuk
  /// tak terduga (bukan list, entri cacat) — yang tak terbaca cukup dilewati,
  /// bukan menjatuhkan penanganan error.
  static List<PendingGroupMember> listFromWire(Object? data) {
    if (data is! List) return const [];
    final result = <PendingGroupMember>[];
    for (final entry in data) {
      if (entry is Map<String, dynamic>) {
        final parsed = fromWire(entry);
        if (parsed != null) result.add(parsed);
      }
    }
    return result;
  }

  @override
  List<Object?> get props => [userId, name, image];
}
