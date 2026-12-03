import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';

import '../../domain/entities/ambient_sound.dart';
import 'ambient_sound_picker.dart';

/// Kartu tiga baris untuk mengganti sumber audio: qari, surah, suara latar.
///
/// Bentuknya mengikuti baris "Qari murottal" di halaman preferensi bacaan —
/// avatar berbingkai gradient, nama, badge gaya, lalu chevron.
class PlayerSourceCard extends StatelessWidget {
  final Reciter? reciter;
  final int surahCount;
  final AmbientSound ambient;
  final double ambientVolume;
  final bool ambientLoading;

  /// Info timer tidur, mis. "Mati 15 mnt". Ditampilkan di baris suara latar.
  final String? sleepTimerLabel;
  final VoidCallback onSelectQari;
  final VoidCallback onSelectSurah;
  final VoidCallback onSelectAmbient;

  const PlayerSourceCard({
    super.key,
    required this.reciter,
    required this.surahCount,
    required this.ambient,
    required this.ambientVolume,
    this.ambientLoading = false,
    this.sleepTimerLabel,
    required this.onSelectQari,
    required this.onSelectSurah,
    required this.onSelectAmbient,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return QfSurfaceCard(
      radius: 16.0,
      child: Column(
        children: [
          _SourceRow(
            leading: _ReciterAvatar(reciter: reciter),
            title: l10n.playerSourceReciterTitle,
            value: reciter?.displayName ?? l10n.playerSelectReciter,
            badge: reciter?.style,
            onTap: onSelectQari,
          ),
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          _SourceRow(
            leading: Container(
              width: 40.0,
              height: 40.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.edgeSoft,
              ),
              child: Icon(
                LucideIcons.listMusic,
                size: 18.0,
                color: colors.muted,
              ),
            ),
            title: l10n.playerSourceSurahTitle,
            value: l10n.playerSelectSurah,
            badge: l10n.playerSurahCount(surahCount),
            onTap: onSelectSurah,
          ),
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          _SourceRow(
            leading: Container(
              width: 40.0,
              height: 40.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ambient == AmbientSound.none
                    ? colors.edgeSoft
                    : colors.accentSoft,
              ),
              child: Icon(
                ambientSoundIcon(ambient),
                size: 18.0,
                color: ambient == AmbientSound.none
                    ? colors.muted
                    : colors.accent,
              ),
            ),
            title: l10n.playerAmbientSound,
            value: ambientLoading
                ? l10n.playerLoading
                : ambientSoundLabel(l10n, ambient),
            badge:
                sleepTimerLabel ??
                (ambientLoading || ambient == AmbientSound.none
                    ? null
                    : '${(ambientVolume * 100).round()}%'),
            onTap: onSelectAmbient,
          ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String value;
  final String? badge;
  final VoidCallback onTap;

  const _SourceRow({
    required this.leading,
    required this.title,
    required this.value,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                  const SizedBox(height: 2.0),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.copyWith(
                            color: colors.ink,
                            fontSize: 14.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (badge != null && badge!.isNotEmpty) ...[
                        const SizedBox(width: 6.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.0,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.edgeSoft,
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                          child: Text(
                            badge!,
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 10.0,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18.0, color: colors.muted),
          ],
        ),
      ),
    );
  }
}

/// Avatar bulat qari dengan bingkai gradient — sama dengan baris qari di
/// preferensi bacaan.
class _ReciterAvatar extends StatelessWidget {
  final Reciter? reciter;

  const _ReciterAvatar({required this.reciter});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasReciter = reciter != null;

    return Container(
      width: 40.0,
      height: 40.0,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: hasReciter
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.accent.withValues(alpha: 0.65),
                  colors.edgeSoft,
                ],
              )
            : null,
        color: hasReciter ? null : colors.edgeSoft,
      ),
      child: Container(
        padding: const EdgeInsets.all(1.0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.surface,
        ),
        child: ClipOval(
          child: hasReciter
              ? Image.asset(
                  'assets/images/reciters/${reciter!.id}.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(LucideIcons.mic, size: 18.0, color: colors.muted),
                )
              : Icon(LucideIcons.mic, size: 18.0, color: colors.muted),
        ),
      ),
    );
  }
}
