import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/avatar/qf_avatar.dart';

import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/relay_slot_member.dart';

// `AvatarSource` sengaja tetap bisa diimpor dari sini oleh pemanggil lama.
export '../../../../core/widgets/avatar/qf_avatar.dart' show AvatarSource;

/// Avatar bulat: foto bila tersedia, kalau tidak inisial nama.
///
/// Dipakai di daftar anggota dan pada tumpukan avatar kartu grup. Monokrom
/// netral (`edgeSoft` + teks `ink`) supaya tetap setia pada palet
/// putih–hitam–hijau dan tidak menambah warna baru.
///
/// **Foto.** [photo] menerima tautan jaringan maupun aset lokal; `null` (atau
/// kosong) berarti anggota belum punya foto dan yang tampil adalah inisial.
/// Foto yang gagal dimuat juga jatuh ke inisial, bukan kotak kosong.
class GroupMemberAvatar extends StatelessWidget {
  final KhatamGroupMember member;
  final double size;

  /// Foto profil: URL (`http…`) atau aset (`assets/…`). `null` → inisial.
  final String? photo;

  /// Ring tipis — dipakai saat avatar ditumpuk agar tiap bulatan terpisah jelas
  /// dari yang di belakangnya. [ringColor] menyesuaikan warna latar di
  /// belakangnya; bawaannya `surface`.
  final bool showRing;
  final Color? ringColor;

  /// Warna inisial. Bawaannya hijau lembut (`accent` dengan transparansi) —
  /// lebih hidup tapi tetap tenang dibanding hitam pekat, supaya daftar
  /// anggota terasa bersih dan elegan.
  final Color? textColor;

  const GroupMemberAvatar({
    super.key,
    required this.member,
    this.size = 40.0,
    this.photo,
    this.showRing = false,
    this.ringColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) => _buildAvatar(
    context,
    initials: member.initials,
    photo: photo,
    size: size,
    showRing: showRing,
    ringColor: ringColor,
    textColor: textColor,
  );
}

/// Gaya yang sama untuk [GroupMemberAvatar] dan [RelaySlotAvatar].
Widget _buildAvatar(
  BuildContext context, {
  required String initials,
  required String? photo,
  required double size,
  required bool showRing,
  required Color? ringColor,
  required Color? textColor,
}) {
  final colors = context.colors;

  return QfAvatar(
    source: AvatarSource.from(photo),
    initials: initials,
    size: size,
    backgroundColor: colors.edgeSoft,
    initialsStyle: context.typography.label.copyWith(
      color: textColor ?? colors.accent.withValues(alpha: 0.5),
      fontWeight: FontWeight.w600,
      fontSize: size * 0.38,
      letterSpacing: 0.2,
    ),
    showRing: showRing,
    ringColor: ringColor,
  );
}

/// Avatar ringan untuk pemegang porsi relay (`RelaySlotMember`) — hanya butuh
/// `{ name, image }`, tanpa `KhatamGroupMember` penuh.
///
/// Dipakai papan giliran & kartu "Giliran berikutnya" supaya mereka tak perlu
/// memuat Detail (`GET /groups/{id}`) hanya demi menampilkan pemegang; nama &
/// fotonya sudah dibawa `RelaySlot.member` (`docs/api-contract.md` §3.20.0).
class RelaySlotAvatar extends StatelessWidget {
  final RelaySlotMember member;
  final double size;
  final bool showRing;
  final Color? ringColor;
  final Color? textColor;

  const RelaySlotAvatar({
    super.key,
    required this.member,
    this.size = 40.0,
    this.showRing = false,
    this.ringColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) => _buildAvatar(
    context,
    initials: member.initials,
    photo: member.image,
    size: size,
    showRing: showRing,
    ringColor: ringColor,
    textColor: textColor,
  );
}

/// Badge ringkas jumlah anggota yang tidak ikut tampil di tumpukan avatar.
///
/// Bulatan netral yang senada dengan [GroupMemberAvatar] supaya menyatu saat
/// ditumpuk, dengan teks **+N** tegas di tengah. Dipakai baik oleh baris
/// kehadiran ruang tunggu maupun pratinjau undangan di sheet konfirmasi.
class GroupMoreBadge extends StatelessWidget {
  /// Jumlah yang diringkas — ditampilkan sebagai `+N`.
  final int count;

  final double size;

  /// Warna ring pembatas, mengikuti latar di belakangnya agar tiap bulatan
  /// terpisah jelas. Bawaannya `surface`.
  final Color? ringColor;

  const GroupMoreBadge({
    super.key,
    required this.count,
    this.size = 34.0,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor ?? colors.surface, width: 2.0),
      ),
      child: Text(
        '+$count',
        maxLines: 1,
        style: typography.caption.copyWith(
          color: colors.body,
          fontSize: size * 0.32,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
