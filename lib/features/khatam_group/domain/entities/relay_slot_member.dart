import 'package:equatable/equatable.dart';

/// Identitas pemegang satu porsi pada papan giliran
/// (`docs/api-contract.md` §3.20.0 `RelaySlotMember`).
///
/// Ini **satu-satunya tempat nama pemegang dibawa** pada relay — sengaja ringan:
/// hanya `{ id, name, image }`, bukan status keanggotaan/consent/progres yang
/// tetap tinggal di `KhatamGroupMember`. Karena itu papan giliran tak perlu
/// memuat Detail (`GET /groups/{id}`) hanya demi menampilkan pemegang.
class RelaySlotMember extends Equatable {
  /// userID pemegang porsi.
  final String id;

  /// Nama tampil pemegang. Untuk porsi milik pemanggil (`isMe:true`) tanpa nama,
  /// server mengirim `"Kamu"`.
  final String name;

  /// URL foto profil; `null` bila belum ada foto — UI menampilkan inisial.
  final String? image;

  const RelaySlotMember({required this.id, required this.name, this.image});

  /// Inisial 1–2 huruf dari [name] untuk avatar bulat. Murni teks — tak
  /// menyentuh Flutter, jadi aman di lapisan domain. Sama aturannya dengan
  /// `KhatamGroupMember.initials`.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final word = parts.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  List<Object?> get props => [id, name, image];
}
