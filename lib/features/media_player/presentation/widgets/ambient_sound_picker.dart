import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/ambient_sound.dart';

/// Label terlokalisasi per jenis suara latar.
String ambientSoundLabel(AppLocalizations l10n, AmbientSound sound) {
  return switch (sound) {
    AmbientSound.none => l10n.playerAmbientOff,
    AmbientSound.rain => l10n.playerAmbientRain,
    AmbientSound.wind => l10n.playerAmbientWind,
    AmbientSound.ocean => l10n.playerAmbientOcean,
    AmbientSound.fire => l10n.playerAmbientFire,
    AmbientSound.forest => l10n.playerAmbientForest,
    AmbientSound.night => l10n.playerAmbientNight,
  };
}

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

/// Pemilih suara latar berbentuk deret ikon horizontal.
class AmbientSoundPicker extends StatelessWidget {
  final AmbientSound selected;
  final bool isLoading;
  final ValueChanged<AmbientSound> onSelected;

  const AmbientSoundPicker({
    super.key,
    required this.selected,
    this.isLoading = false,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
            isLoading: isLoading && sound == selected,
            onTap: () => onSelected(sound),
          );
        },
      ),
    );
  }
}

/// Satu ubin suara latar: lingkaran ikon di atas label pendek.
class _AmbientTile extends StatelessWidget {
  final AmbientSound sound;
  final bool isSelected;
  final bool isLoading;
  final VoidCallback onTap;

  const _AmbientTile({
    required this.sound,
    required this.isSelected,
    required this.isLoading,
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
              child: isLoading
                  ? Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: colors.accent,
                      ),
                    )
                  : Icon(
                      ambientSoundIcon(sound),
                      size: 19.0,
                      color: isSelected ? colors.accent : colors.muted,
                    ),
            ),
            const SizedBox(height: 6.0),
            Text(
              isLoading
                  ? context.l10n.playerLoading
                  : ambientSoundLabel(context.l10n, sound),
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
