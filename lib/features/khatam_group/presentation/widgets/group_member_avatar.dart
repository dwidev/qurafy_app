import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/relay_slot_member.dart';

/// Sumber foto avatar, atau `null` bila yang harus tampil adalah inisial.
///
/// Dipisah dari widget supaya keputusan "foto atau inisial" dan "jaringan atau
/// aset" bisa diuji tanpa merender gambar — `Image.network`/`AssetImage`
/// melakukan I/O yang tak ada di lingkungan test.
sealed class AvatarSource {
  const AvatarSource();

  /// [photo] apa adanya dari server: `null`, kosong, atau hanya spasi berarti
  /// **tidak ada foto** — bukan URL kosong yang bikin `Image.asset('')` gagal.
  static AvatarSource? from(String? photo) {
    final trimmed = photo?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.startsWith('http')
        ? _NetworkAvatarSource(trimmed)
        : _AssetAvatarSource(trimmed);
  }
}

final class _NetworkAvatarSource extends AvatarSource {
  final String url;

  const _NetworkAvatarSource(this.url);
}

final class _AssetAvatarSource extends AvatarSource {
  final String assetName;

  const _AssetAvatarSource(this.assetName);
}

/// Bulatan avatar bersama: foto bila [source] ada, kalau tidak [initials].
///
/// Dipakai [GroupMemberAvatar] (data `KhatamGroupMember`) dan [RelaySlotAvatar]
/// (data ringan `RelaySlotMember`) supaya keduanya tampil identik tanpa
/// menduplikasi penyusunan klip/border.
class _AvatarCircle extends StatelessWidget {
  final AvatarSource? source;
  final String initials;
  final double size;
  final bool showRing;
  final Color? ringColor;
  final Color? textColor;

  const _AvatarCircle({
    required this.source,
    required this.initials,
    required this.size,
    this.showRing = false,
    this.ringColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final ringWidth = showRing ? 2.0 : 0.0;

    final circle = Container(
      width: size,
      height: size,
      alignment: source == null ? Alignment.center : null,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.edgeSoft, shape: BoxShape.circle),
      child: source == null
          ? _initials(typography, colors)
          : _AvatarPhoto(
              source: source!,
              size: size,
              fallback: _initials(typography, colors),
            ),
    );

    if (ringWidth == 0.0) return circle;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          circle,
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: ringColor ?? colors.surface,
                  width: ringWidth,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _initials(QurafyTypography typography, QurafyColors colors) => Text(
    initials,
    style: typography.label.copyWith(
      color: textColor ?? colors.accent.withValues(alpha: 0.5),
      fontWeight: FontWeight.w600,
      fontSize: size * 0.38,
      letterSpacing: 0.2,
    ),
  );
}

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
  Widget build(BuildContext context) {
    return _AvatarCircle(
      source: AvatarSource.from(photo),
      initials: member.initials,
      size: size,
      showRing: showRing,
      ringColor: ringColor,
      textColor: textColor,
    );
  }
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
  Widget build(BuildContext context) {
    return _AvatarCircle(
      source: AvatarSource.from(member.image),
      initials: member.initials,
      size: size,
      showRing: showRing,
      ringColor: ringColor,
      textColor: textColor,
    );
  }
}

/// Foto bulat dengan fallback ke inisial bila gambar gagal dimuat.
class _AvatarPhoto extends StatelessWidget {
  final AvatarSource source;
  final double size;
  final Widget fallback;

  const _AvatarPhoto({
    required this.source,
    required this.size,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    // Decode di ukuran tampil × DPR, bukan ukuran asli — foto 1000 px di
    // bulatan 18 px memakan memori 25× lipat.
    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1200);

    // `fit` menahan rasio asli, jadi foto non-persegi tidak gepeng seperti
    // `policy: exact` (setara `BoxFit.fill`). `errorBuilder` tetap sama.
    return switch (source) {
      _NetworkAvatarSource(:final url) => _Fit(
        provider: ResizeImage(
          NetworkImage(url),
          width: cacheSize,
          height: cacheSize,
          policy: ResizeImagePolicy.fit,
        ),
        fallback: fallback,
      ),
      _AssetAvatarSource(:final assetName) => _Fit(
        provider: AssetImage(assetName),
        fallback: fallback,
      ),
    };
  }
}

/// Isi penuh bulatan avatar, jatuh ke [fallback] bila gambar gagal dimuat.
///
/// [SizedBox.expand] memaksa gambar meregang ke seluruh kotak; tanpa itu
/// `Image` menyusut ke ukuran intrinsiknya (atau mengikuti rasio gambarnya) dan
/// `BoxFit.cover` tak punya kotak untuk di-cover. Kliping bundar diurus induk
/// (`Container` dengan `Clip.antiAlias`), jadi di sini cukup meregangkan.
class _Fit extends StatelessWidget {
  final ImageProvider provider;
  final Widget fallback;

  const _Fit({required this.provider, required this.fallback});

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Image(
      image: provider,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Center(child: fallback),
    ),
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
