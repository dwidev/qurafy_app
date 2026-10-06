import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/khatam_group_member.dart';

/// Avatar bulat: foto bila tersedia, kalau tidak inisial nama.
///
/// Dipakai di daftar anggota dan pada tumpukan avatar kartu grup. Monokrom
/// netral (`edgeSoft` + teks `ink`) supaya tetap setia pada palet
/// putih–hitam–hijau dan tidak menambah warna baru.
///
/// **Siap foto.** [photo] menerima tautan jaringan maupun aset lokal; selama
/// masih `null` (anggota belum punya foto), yang tampil adalah inisial. Begitu
/// entitas anggota membawa foto, cukup isikan [photo] di sini — seluruh tempat
/// yang memakai avatar ini ikut menampilkan foto tanpa perubahan lain.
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
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final ringWidth = showRing ? 2.0 : 0.0;
    final photo = this.photo;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: photo != null ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        shape: BoxShape.circle,
        border: showRing
            ? Border.all(color: ringColor ?? colors.surface, width: ringWidth)
            : null,
      ),
      child: photo == null
          ? _initials(typography, colors)
          : _AvatarPhoto(photo: photo, fallback: _initials(typography, colors)),
    );
  }

  Widget _initials(QurafyTypography typography, QurafyColors colors) => Text(
    member.initials,
    style: typography.label.copyWith(
      color: textColor ?? colors.accent.withValues(alpha: 0.5),
      fontWeight: FontWeight.w600,
      fontSize: size * 0.38,
      letterSpacing: 0.2,
    ),
  );
}

/// Foto bulat dengan fallback ke inisial bila gambar gagal dimuat.
class _AvatarPhoto extends StatelessWidget {
  final String photo;
  final Widget fallback;

  const _AvatarPhoto({required this.photo, required this.fallback});

  @override
  Widget build(BuildContext context) {
    final isRemote = photo.startsWith('http');
    return isRemote
        ? Image.network(
            photo,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => fallback,
          )
        : Image.asset(
            photo,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => fallback,
          );
  }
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
