import 'package:equatable/equatable.dart';

/// Info undangan satu grup Khatam Bareng (`docs/api-contract.md` §3.20.7).
class GroupInvite extends Equatable {
  /// Kode undangan: 6 karakter base32 tanpa prefix, mis. `A2B3C4`
  /// (alfabet tanpa `I`/`O`/`0`/`1`).
  final String code;

  /// Tautan undangan yang di-QR-kan & dibagikan — **dari server**, dipakai apa
  /// adanya (mobile tidak menyusun). Mis. `https://qurafy.app/join/A2B3C4`.
  final String inviteLink;

  /// `true` = host menekan "Stop undangan". Grup tetap jalan; hanya penerimaan
  /// anggota yang ditutup.
  final bool isClosed;

  /// Timestamp saat ditutup, atau `null`.
  final DateTime? closedAt;

  /// Batas undangan.
  final DateTime? validUntil;

  const GroupInvite({
    required this.code,
    required this.inviteLink,
    required this.isClosed,
    this.closedAt,
    this.validUntil,
  });

  @override
  List<Object?> get props => [code, inviteLink, isClosed, closedAt, validUntil];
}
