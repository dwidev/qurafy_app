import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/ambient_sound.dart';
import 'player_gradient_track_shape.dart';

/// Ikon per jenis suara latar.
IconData ambientSoundIcon(AmbientSound sound) {
  switch (sound) {
    case AmbientSound.none:
      return LucideIcons.audioLinesOff;
    case AmbientSound.rain:
      return LucideIcons.cloudRain;
    case AmbientSound.wind:
      return LucideIcons.wind;
    case AmbientSound.ocean:
      return LucideIcons.waves;
    case AmbientSound.fire:
      return LucideIcons.flame;
    case AmbientSound.forest:
      return LucideIcons.trees;
    case AmbientSound.night:
      return LucideIcons.moonStar;
  }
}

/// Pemilih suara latar berbentuk deret ikon horizontal, dengan pengatur volume
/// yang hanya muncul saat ada suara yang dipilih.
class AmbientSoundPicker extends StatelessWidget {
  final AmbientSound selected;
  final double volume;
  final ValueChanged<AmbientSound> onSelected;
  final ValueChanged<double> onVolumeChanged;

  const AmbientSoundPicker({
    super.key,
    required this.selected,
    required this.volume,
    required this.onSelected,
    required this.onVolumeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        SizedBox(
          height: 92.0,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            itemCount: AmbientSound.values.length,
            separatorBuilder: (context, index) => const SizedBox(width: 6.0),
            itemBuilder: (context, index) {
              final sound = AmbientSound.values[index];
              return _AmbientTile(
                sound: sound,
                isSelected: sound == selected,
                onTap: () => onSelected(sound),
              );
            },
          ),
        ),
        if (selected != AmbientSound.none) ...[
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          Padding(
            padding: const EdgeInsets.fromLTRB(0.0, 10.0, 0.0, 6.0),
            child: Row(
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
                    child: Slider(value: volume, onChanged: onVolumeChanged),
                  ),
                ),
                Icon(LucideIcons.volume2, size: 15.0, color: colors.muted),
                const SizedBox(width: 8.0),
                SizedBox(
                  width: 34.0,
                  child: Text(
                    '${(volume * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: context.typography.caption.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Satu ubin suara latar: lingkaran ikon di atas label pendek.
class _AmbientTile extends StatelessWidget {
  final AmbientSound sound;
  final bool isSelected;
  final VoidCallback onTap;

  const _AmbientTile({
    required this.sound,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.0),
      child: SizedBox(
        width: 62.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 44.0,
              height: 44.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? colors.accentSoft : colors.edgeSoft,
                border: isSelected
                    ? Border.all(
                        color: colors.accent.withValues(alpha: 0.35),
                        width: 1.0,
                      )
                    : null,
              ),
              child: Icon(
                ambientSoundIcon(sound),
                size: 19.0,
                color: isSelected ? colors.accent : colors.muted,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              sound.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                fontSize: 11.5,
                color: isSelected ? colors.ink : colors.muted,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
