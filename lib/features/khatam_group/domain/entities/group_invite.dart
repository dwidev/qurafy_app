import 'package:equatable/equatable.dart';

/// Info undangan satu grup Khatam Bareng (`docs/api-contract.md` §3.20.7).
class GroupInvite extends Equatable {
  /// Kode undangan, format `GRP-XXXX-XXXX`.
  final String code;

  /// Tautan yang di-QR-kan & dibagikan.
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
