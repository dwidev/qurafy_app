import 'package:flutter/material.dart';

import '../../extensions/context_extension.dart';

/// Sumber foto avatar, atau `null` bila yang harus tampil adalah inisial.
///
/// Dipisah dari widget supaya keputusan "foto atau inisial" dan "jaringan atau
/// aset" bisa diuji tanpa merender gambar — `Image.network`/`AssetImage`
/// melakukan I/O yang tak ada di lingkungan test.
sealed class AvatarSource {
  const AvatarSource();

  /// [photo] apa adanya dari server: `null`, kosong, atau hanya spasi berarti
  /// **tidak ada foto** — bukan URL kosong yang bikin `Image.asset('')` gagal.
  /// String yang bukan `http…` diperlakukan sebagai aset lokal.
  static AvatarSource? from(String? photo) {
    final trimmed = photo?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.startsWith('http')
        ? _NetworkAvatarSource(trimmed)
        : _AssetAvatarSource(trimmed);
  }

  /// Selalu lewat jaringan, sama seperti pemanggil lama yang memakai
  /// `NetworkImage` untuk semua foto — aset lokal pun gagal ke inisial.
  static AvatarSource? network(String? photo) {
    final trimmed = photo?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _NetworkAvatarSource(trimmed);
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

/// Satu-satunya tempat aturan avatar: foto (jaringan/aset) yang di-decode
/// seukuran tampil, fallback inisial, dan keadaan tersembunyi.
///
/// Varian tampilan (bulat/kotak, warna latar, gaya inisial, ring) tetap
/// diatur pemanggil; yang tidak boleh diduplikasi adalah aturan memuat foto.
class QfAvatar extends StatelessWidget {
  /// Foto; `null` berarti tak ada foto dan yang tampil adalah [initials].
  final AvatarSource? source;

  /// Teks pengganti foto — dihitung pemanggil dari nama.
  final String initials;

  /// Sisi kotak avatar, px.
  final double size;

  /// Latar di belakang foto sekaligus bidang inisial.
  final Color backgroundColor;

  final TextStyle initialsStyle;

  /// `null` = bulat; selain itu sudut membulat.
  final BorderRadius? borderRadius;

  /// Ring tipis di tepi, dipakai saat avatar ditumpuk.
  final bool showRing;
  final Color? ringColor;

  /// Saat tersembunyi, [hiddenChild] menggantikan foto **dan** inisial.
  final bool hidden;
  final Widget? hiddenChild;

  /// Tampilkan inisial selama foto masih dimuat, bukan bidang kosong.
  final bool initialsWhileLoading;

  /// Posisi inisial saat foto gagal dimuat. `null` membiarkan inisial di
  /// kotak penuh tanpa dipusatkan (perilaku kartu profil yang sudah ada).
  final Alignment? initialsAlignment;

  const QfAvatar({
    super.key,
    required this.source,
    required this.initials,
    required this.size,
    required this.backgroundColor,
    required this.initialsStyle,
    this.borderRadius,
    this.showRing = false,
    this.ringColor,
    this.hidden = false,
    this.hiddenChild,
    this.initialsWhileLoading = false,
    this.initialsAlignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    // Decode di ukuran tampil × DPR, bukan ukuran asli — foto 1000 px di
    // bulatan 18 px memakan memori 25× lipat.
    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1200);

    final initialsText = Text(initials, style: initialsStyle);
    final fallback = initialsAlignment == null
        ? initialsText
        : Center(child: initialsText);

    final Widget child;
    if (hidden) {
      child = hiddenChild ?? const SizedBox.shrink();
    } else if (source == null) {
      child = initialsText;
    } else {
      child = SizedBox.expand(
        child: Image(
          image: _providerFor(source!, cacheSize),
          fit: BoxFit.cover,
          loadingBuilder: initialsWhileLoading
              ? (_, image, progress) => progress == null ? image : fallback
              : null,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }

    final box = Container(
      width: size,
      height: size,
      alignment: source == null || hidden ? Alignment.center : null,
      clipBehavior: borderRadius == null ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: borderRadius == null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: borderRadius,
      ),
      child: child,
    );
    final circle = borderRadius == null
        ? box
        : ClipRRect(borderRadius: borderRadius!, child: box);

    if (!showRing) return circle;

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
                  color: ringColor ?? context.colors.surface,
                  width: 2.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// `fit` menahan rasio asli, jadi foto non-persegi tidak gepeng seperti
  /// `policy: exact` (setara `BoxFit.fill`).
  ImageProvider _providerFor(AvatarSource source, int cacheSize) {
    return switch (source) {
      _NetworkAvatarSource(:final url) => ResizeImage(
        NetworkImage(url),
        width: cacheSize,
        height: cacheSize,
        policy: ResizeImagePolicy.fit,
      ),
      _AssetAvatarSource(:final assetName) => ResizeImage(
        AssetImage(assetName),
        width: cacheSize,
        height: cacheSize,
        policy: ResizeImagePolicy.fit,
      ),
    };
  }
}
