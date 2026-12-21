import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_destructive_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/avatar/qf_avatar.dart';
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

    return QfAvatar(
      // Foto profil selalu dari jaringan; aset lokal pun jatuh ke inisial.
      source: AvatarSource.network(photo),
      initials: name.isNotEmpty ? name[0] : 'U',
      size: _size,
      backgroundColor: colors.ink,
      borderRadius: _radius,
      initialsStyle: typography.fontVoice.copyWith(
        color: colors.surface,
        fontSize: 22,
        fontWeight: FontWeight.w500,
      ),
      // Kartu profil tidak memusatkan inisial saat foto gagal dimuat.
      initialsAlignment: null,
    );
  }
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
  final String? subtitle;
  final String? trailingText;
  final Widget? trailingWidget;
  final Widget? bottomWidget;
  final VoidCallback? onTap;

  const SettingsItem({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
                          fontSize: 14.0,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2.0),
                        Text(
                          subtitle!,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingText != null) ...[
                  const SizedBox(width: QurafySpacing.space2),
                  Flexible(
                    fit: FlexFit.tight,
                    child: Text(
                      trailingText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: typography.label.copyWith(color: colors.muted),
                    ),
                  ),
                  const SizedBox(width: 2.0),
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
