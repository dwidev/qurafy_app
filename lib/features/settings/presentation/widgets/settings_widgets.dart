import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_destructive_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';

class ProfileCard extends StatelessWidget {
  final String name;
  final String email;

  /// URL foto profil (`User.image`, §1.1) atau `null` bila pengguna belum
  /// punya foto — saat itu yang tampil adalah inisial nama. Foto gagal dimuat
  /// pun jatuh ke inisial, bukan kotak kosong.
  final String? photo;

  final VoidCallback? onTap;

  /// Status langganan Pro — menentukan baris Pro di bawah: badge "PRO" aktif
  /// atau ajakan "Upgrade ke Pro".
  final bool isPro;

  /// Aksi untuk membuka halaman paket langganan.
  final VoidCallback? onUpgradeTap;

  const ProfileCard({
    super.key,
    required this.name,
    required this.email,
    this.photo,
    this.onTap,
    this.isPro = false,
    this.onUpgradeTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Permukaan memakai `QfSurfaceCard` — resep kartu putih app ini
    // (radius 20, border `edgeSoft`, bayangan sangat halus) ada di satu tempat.
    // Tanpa `padding`: tiap baris di dalamnya mengatur napasnya sendiri.
    return QfSurfaceCard(
      child: Column(
        children: [
          // Identitas pengguna
          Padding(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            child: Row(
              children: [
                _ProfileAvatar(name: name, photo: photo),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.w500,
                                color: colors.ink,
                                fontSize: 16.0,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (isPro) ...[
                            const SizedBox(width: 6.0),
                            const QfProMedalBadge(size: 16.0),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        email,
                        style: typography.caption.copyWith(color: colors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Baris Pro — satu kesatuan yang bisa di-tap, tanpa tombol tempelan.
          // `Material` sendiri tidak perlu: `QfSurfaceCard` sudah menyediakan
          // satu permukaan ink, dan `Material` opaque di dalamnya justru
          // menutup ripple kartu.
          Divider(height: 1, thickness: 1, color: colors.edgeSoft),
          InkWell(
            onTap: onUpgradeTap,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space3 + 1,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Icon(
                      LucideIcons.crown,
                      size: 17.0,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isPro)
                          const QfQurafyProWordmark(
                            fontSize: 14.0,
                            badgeSize: 9.0,
                          )
                        else
                          Text(
                            context.l10n.settingsUpgradeToPro,
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.0,
                              color: colors.ink,
                            ),
                          ),
                        const SizedBox(height: 2.0),
                        Text(
                          isPro
                              ? context.l10n.settingsProActiveSubtitle
                              : context.l10n.settingsFreePlanSubtitle,
                          style: typography.caption.copyWith(
                            fontSize: 11.5,
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevronRight, size: 18, color: colors.faint),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar kotak kartu profil: foto bila ada, kalau tidak inisial nama.
///
/// Kliping di induk dan gambar diregangkan penuh — bukan `alignment` + `Image`
/// berukuran intrinsik, yang membuat foto berhenti di tengah dan menyisakan
/// celah di tepi kotak.
class _ProfileAvatar extends StatelessWidget {
  final String name;
  final String? photo;

  const _ProfileAvatar({required this.name, this.photo});

  static const double _size = 48.0;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final url = photo?.trim();
    final hasPhoto = url != null && url.isNotEmpty;
    // Decode di ukuran tampil × DPR, bukan resolusi asli foto.
    final cacheSize = (_size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1200);

    return ClipRRect(
      borderRadius: _radius,
      child: Container(
        width: _size,
        height: _size,
        alignment: hasPhoto ? null : Alignment.center,
        // Latar kotak avatar memakai `ink`, bukan hex `#0A0A0A`: di light mode
        // hasilnya sama (tinta paling pekat), di dark mode ia ikut terang
        // sehingga inisial/ornamenya tetap punya bidang yang terbaca.
        color: colors.ink,
        child: hasPhoto
            ? SizedBox.expand(
                child: Image(
                  image: ResizeImage(
                    NetworkImage(url),
                    width: cacheSize,
                    height: cacheSize,
                    policy: ResizeImagePolicy.fit,
                  ),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _initials(typography, colors),
                ),
              )
            : _initials(typography, colors),
      ),
    );
  }

  Widget _initials(QurafyTypography typography, QurafyColors colors) => Text(
    name.isNotEmpty ? name[0] : 'U',
    style: typography.fontVoice.copyWith(
      color: colors.surface,
      fontSize: 22,
      fontWeight: FontWeight.w500,
    ),
  );
}

class SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const SettingsGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // We build the children list with Divider between them
    final List<Widget> items = [];
    for (int i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i < children.length - 1) {
        items.add(Divider(color: colors.edgeSoft, height: 1, thickness: 1));
      }
    }

    // Permukaan kartu diserahkan ke `QfSurfaceCard`; di sini tinggal urusan
    // isi — deret item yang dipisah garis tipis, hilang di item terakhir.
    return QfSurfaceCard(child: Column(children: items));
  }
}

class SettingsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final Widget? trailingWidget;
  final Widget? bottomWidget;
  final VoidCallback? onTap;

  const SettingsItem({
    super.key,
    required this.icon,
    required this.title,
    this.trailingText,
    this.trailingWidget,
    this.bottomWidget,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Tanpa `Material` pembungkus: `QfSurfaceCard` di induknya sudah satu
    // permukaan ink, jadi tiap baris cukup `InkWell` agar riaknya menyatu.
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3 + 1,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Ikon dalam badge lembut — lebih modern daripada ikon polos.
                Container(
                  width: 36.0,
                  height: 36.0,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: Icon(icon, size: 18.0, color: colors.ink),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Text(
                    title,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      // w500 (bukan bold): hierarki judul baris dibawa posisi
                      // dan warna `ink`, bukan ketebalan.
                      fontWeight: FontWeight.w500,
                      fontSize: 14.0,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  // `label` 13sp adalah token untuk teks pendek di samping
                  // judul baris — bukan `caption` dengan ukuran 13 yang
                  // memaksa ukuran token melampaui skala aslinya.
                  Text(
                    trailingText!,
                    style: typography.label.copyWith(color: colors.muted),
                  ),
                  const SizedBox(width: 2),
                ],
                if (trailingWidget != null)
                  trailingWidget!
                else if (onTap != null)
                  Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
              ],
            ),
            if (bottomWidget != null) ...[
              const SizedBox(height: QurafySpacing.space2 + 2),
              bottomWidget!,
            ],
          ],
        ),
      ),
    );
  }
}

class LogoutButton extends StatelessWidget {
  final VoidCallback? onTap;

  const LogoutButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return QfDestructiveButton(
      label: context.l10n.settingsLogoutTitle,
      icon: LucideIcons.logOut,
      onPressed: onTap,
    );
  }
}
