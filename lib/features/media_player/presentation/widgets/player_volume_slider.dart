import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

import 'player_gradient_track_shape.dart';

/// Baris kontrol volume dengan ikon speaker kecil/besar dan persentase.
///
/// Dipakai untuk dua jalur suara yang terpisah: murottal dan suara latar.
class PlayerVolumeSlider extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  /// Dipanggil sekali setelah jari dilepas. Dipakai untuk menyimpan preferensi
  /// supaya geseran slider tidak menulis disk puluhan kali.
  final ValueChanged<double>? onChangeEnd;

  const PlayerVolumeSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: typography.caption.copyWith(color: colors.muted)),
        Row(
          children: [
            Icon(LucideIcons.volume1, size: 15.0, color: colors.muted),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4.0,
                  activeTrackColor: colors.accent,
                  inactiveTrackColor: colors.edge,
                  thumbColor: colors.accent,
                  overlayColor: colors.accent.withValues(alpha: 0.12),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7.0,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14.0,
                  ),
                  trackShape: PlayerGradientTrackShape(
                    gradient: kPlayerTrackGradient,
                  ),
                ),
                child: Slider(
                  value: value,
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
            ),
            Icon(LucideIcons.volume2, size: 15.0, color: colors.muted),
            const SizedBox(width: 8.0),
            SizedBox(
              width: 34.0,
              child: Text(
                '${(value * 100).round()}%',
                textAlign: TextAlign.end,
                style: typography.caption.copyWith(color: colors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
