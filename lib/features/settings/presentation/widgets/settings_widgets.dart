import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_destructive_button.dart';

class ProfileCard extends StatelessWidget {
  final String name;
  final String email;

  /// URL foto profil (`User.image`, §1.1) atau `null` bila pengguna belum
  /// punya foto — saat itu yang tampil adalah inisial nama. Foto gagal dimuat
  /// pun jatuh ke inisial, bukan kotak kosong.
  final String? photo;

  final VoidCallback? onTap;

  const ProfileCard({
    super.key,
    required this.name,
    required this.email,
    this.photo,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.edgeSoft, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            _ProfileAvatar(name: name, photo: photo),
            const SizedBox(width: 16),
            // User Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                ],
              ),
            ),
            // Arrow Right
            Icon(LucideIcons.chevronRight, color: colors.muted, size: 18),
          ],
        ),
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

    return ClipRRect(
      borderRadius: _radius,
      child: Container(
        width: _size,
        height: _size,
        alignment: hasPhoto ? null : Alignment.center,
        color: const Color(0xFF0A0A0A),
        child: hasPhoto
            ? SizedBox.expand(
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _initials(typography, colors),
                ),
              )
            : _initials(typography, colors),
      ),
    );
  }

  Widget _initials(QurafyTypography typography, QurafyColors colors) => Text(
    name.isNotEmpty ? name[0] : 'U',
    style: typography.fontVoice.copyWith(
      color: Colors.white,
      fontSize: 22,
      fontWeight: FontWeight.bold,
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

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(children: items),
    );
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

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: colors.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w500,
                      fontSize: 14.5,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                if (trailingWidget != null)
                  trailingWidget!
                else if (onTap != null)
                  Icon(LucideIcons.chevronRight, size: 16, color: colors.muted),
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
      label: 'Keluar dari Akun',
      icon: LucideIcons.logOut,
      onPressed: onTap,
    );
  }
}
