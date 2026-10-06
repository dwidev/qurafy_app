import 'package:equatable/equatable.dart';

import 'khatam_group.dart';

/// Undangan **pending** kepada pengguna saat ini (`docs/api-contract.md`
/// §3.20.19).
///
/// Saat host membuat grup dengan `inviteUserIds` (§3.20.2), pengguna yang
/// dipilih **tidak langsung menjadi anggota aktif** — mereka masuk sebagai
/// undangan pending dan menunggu keputusan sendiri. Undangan ini **berbeda**
/// dari [GroupInvite] (§3.20.7, kode/tautan *share* milik grup): objek ini
/// adalah undangan yang ditujukan **ke** pemanggil, bukan alat untuk mengundang.
///
/// Undangan kedaluwarsa setelah 7 hari; yang kedaluwarsa tidak lagi muncul di
/// `GET /groups/invitations`.
class GroupInvitation extends Equatable {
  /// ID grup pengundang.
  final String groupId;

  /// Nama grup.
  final String groupName;

  /// Mode grup (terkunci; v1 `estafet`).
  final KhatamGroupMode mode;

  /// Tanggal target grup (`YYYY-MM-DD` pada wire).
  final DateTime targetDate;

  /// ID host pengundang.
  final String hostId;

  /// Nama tampil host.
  final String hostName;

  /// Kapan undangan dikirim.
  final DateTime invitedAt;

  /// Kapan undangan kedaluwarsa.
  final DateTime expiresAt;

  const GroupInvitation({
    required this.groupId,
    required this.groupName,
    required this.mode,
    required this.targetDate,
    required this.hostId,
    required this.hostName,
    required this.invitedAt,
    required this.expiresAt,
  });

  @override
  List<Object?> get props => [
    groupId,
    groupName,
    mode,
    targetDate,
    hostId,
    hostName,
    invitedAt,
    expiresAt,
  ];
}
