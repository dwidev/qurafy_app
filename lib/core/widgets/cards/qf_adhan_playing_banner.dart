import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

/// Kartu kecil di dashboard selama adzan penuh diputar dari dalam aplikasi.
///
/// Berada di `core/widgets` karena dirender halaman Home namun milik fitur
/// waktu sholat; aturan proyek melarang impor widget antar-feature.
class QfAdhanPlayingBanner extends StatelessWidget {
  /// Nama waktu sholat yang sedang berbunyi, mis. "Dzuhur".
  final String prayerName;
  final VoidCallback onStop;

  const QfAdhanPlayingBanner({
    super.key,
    required this.prayerName,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space3,
        QurafySpacing.space3,
      ),
      child: Row(
        children: [
          Icon(LucideIcons.volume2, size: 18, color: colors.accent),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Adzan $prayerName',
                  style: typography.body.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                Text(
                  'Sedang diputar',
                  style: typography.caption.copyWith(
                    fontSize: 12.5,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          QfButton(
            label: 'Hentikan',
            size: QfButtonSize.sm,
            variant: QfButtonVariant.ghost,
            onPressed: onStop,
          ),
        ],
      ),
    );
  }
}
