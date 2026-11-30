import 'package:equatable/equatable.dart';

/// Info undangan satu grup Khatam Bareng (`docs/api-contract.md` §3.20.7).
class GroupInvite extends Equatable {
  /// Kode undangan: 6 karakter base32 tanpa prefix, mis. `A2B3C4`
  /// (alfabet tanpa `I`/`O`/`0`/`1`).
  final String code;

  /// Tautan undangan yang di-QR-kan & dibagikan — **dari server**, dipakai apa
  /// adanya (mobile tidak menyusun). Mis. `https://qurafy.site/join/A2B3C4`.
  final String inviteLink;

  /// `true` = host menekan "Stop undangan". Grup tetap jalan; hanya penerimaan
  /// anggota yang ditutup.
  final bool isClosed;

  /// Timestamp saat ditutup, atau `null`.
  final DateTime? closedAt;

  /// Batas undangan.
  final DateTime? validUntil;

  /// Apakah undangan saat ini benar-benar bisa dipakai join — **otoritas
  /// tunggal** untuk menyalakan/mematikan tombol share (`docs/api-contract.md`
  /// §3.20.7). Server sudah memperhitungkan [isClosed], window 7 hari, **dan**
  /// status grup (`completed`/`archived` menolak anggota baru).
  ///
  /// Klien **tidak** menghitungnya sendiri dari [isClosed]/[validUntil] —
  /// membandingkan [validUntil] (instan UTC akhir hari TZ host) ke jam lokal
  /// device mudah meleset di TZ lain.
  final bool isActive;

  const GroupInvite({
    required this.code,
    required this.inviteLink,
    required this.isClosed,
    this.closedAt,
    this.validUntil,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [
    code,
    inviteLink,
    isClosed,
    closedAt,
    validUntil,
    isActive,
  ];
}
