import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

/// Baris pengaturan "jam" yang seragam untuk pemilih jam kirim.
///
/// Dua baris di layar Pengingat — "Jam kirim" dan "Jam ketika tertinggal" —
/// punya bentuk yang sama: judul + subjudul, nilai jam di kanan, dan ikon
/// penanda yang berubah sesuai status:
///
/// - [locked] (mis. pengguna Free) → gembok **hijau** sebagai petunjuk upgrade,
///   dan seluruh baris diredupkan supaya terbaca nonaktif.
/// - [enabled] `false` (mis. pengingatnya padam) → baris diredupkan tanpa
///   gembok, karena bukan soal paket.
/// - Selain itu → chevron biasa, artinya jam bisa diubah.
///
/// Widget ini menyatukan aturan tersebut supaya kedua pemilih jam tidak
/// menyimpang gayanya.
class ReminderHourTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String time;

  /// Jam terkunci karena paket (Free). Menampilkan gembok hijau.
  final bool locked;

  /// Baris bisa di-tap. Tetap `true` saat [locked] agar paywall tetap terbuka.
  final bool enabled;

  final VoidCallback? onTap;

  const ReminderHourTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.time,
    this.locked = false,
    this.enabled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final dimmed = !enabled || locked;

    return Opacity(
      opacity: dimmed ? 0.5 : 1.0,
      child: QfSettingsTile(
        title: title,
        subtitle: subtitle,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              time,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: QurafySpacing.space1),
            if (locked)
              Icon(LucideIcons.lock, size: 14, color: colors.accent)
            else
              Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
          ],
        ),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
