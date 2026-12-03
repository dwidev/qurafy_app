import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

/// Sakelar utama pengingat harian.
///
/// Menyalakannya selalu aksi pengguna yang tercatat server — tidak ada jalur
/// lain yang membuat pengingat menyala, dan izin sistem tidak dihitung sebagai
/// pilihan itu. Karena itu, bila izin notifikasi ditolak di tingkat sistem,
/// sakelarnya mengarahkan ke pengaturan sistem alih-alih mengirim permintaan:
/// menyalakan pengingat yang tidak mungkin tiba adalah janji yang tidak bisa
/// ditepati.
class DailyReminderSwitchCard extends StatelessWidget {
  final bool isActive;
  final bool permissionGranted;
  final ValueChanged<bool> onChanged;
  final VoidCallback onOpenSystemSettings;

  const DailyReminderSwitchCard({
    super.key,
    required this.isActive,
    required this.permissionGranted,
    required this.onChanged,
    required this.onOpenSystemSettings,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QfSettingsTile(
          title: l10n.reminderDailyTitle,
          subtitle: isActive
              ? l10n.reminderDailyActiveSubtitle
              : l10n.reminderDailyOffSubtitle,
          trailing: Switch.adaptive(
            value: isActive,
            activeTrackColor: colors.accent,
            onChanged: (value) {
              if (value && !permissionGranted) {
                onOpenSystemSettings();
                return;
              }
              onChanged(value);
            },
          ),
        ),
        if (!permissionGranted)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              0,
              QurafySpacing.space4,
              QurafySpacing.space3,
            ),
            child: Text(
              l10n.reminderPermissionDeniedHint,
              style: typography.caption.copyWith(
                color: colors.faint,
                height: 1.5,
              ),
            ),
          ),
      ],
    );
  }
}
