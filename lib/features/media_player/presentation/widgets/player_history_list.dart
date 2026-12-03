import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/reader/qf_reciter_audio_avatar.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/ambient_sound.dart';
import '../../domain/entities/playback_history_entry.dart';
import 'ambient_sound_picker.dart';

/// Deret horizontal riwayat putar: avatar bulat qari di atas nama surah.
class PlayerHistoryList extends StatelessWidget {
  final List<PlaybackHistoryEntry> entries;
  final ValueChanged<PlaybackHistoryEntry> onEntryTap;

  const PlayerHistoryList({
    super.key,
    required this.entries,
    required this.onEntryTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 124.0,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
        itemCount: entries.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10.0),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return _HistoryTile(entry: entry, onTap: () => onEntryTap(entry));
        },
      ),
    );
  }
}

/// Satu ubin riwayat: avatar qari, nama surah, lalu nama qari dan waktunya.
class _HistoryTile extends StatelessWidget {
  final PlaybackHistoryEntry entry;
  final VoidCallback onTap;

  const _HistoryTile({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.0),
      child: SizedBox(
        width: 84.0,
        child: Column(
          children: [
            SizedBox(
              width: 56.0,
              height: 56.0,
              child: Stack(
                children: [
                  QfReciterAudioAvatar(
                    reciterId: entry.reciterId,
                    isPlaying: false,
                    size: 56.0,
                  ),
                  if (entry.ambient != AmbientSound.none)
                    Positioned(
                      right: 0.0,
                      bottom: 0.0,
                      child: _AmbientBadge(sound: entry.ambient),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              entry.surahName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                fontSize: 12.5,
                height: 1.25,
                color: colors.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 1.0),
            Text(
              entry.reciterName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                fontSize: 10.5,
                height: 1.25,
                color: colors.muted,
              ),
            ),
            const SizedBox(height: 1.0),
            Text(
              _formatRelativeDay(context.l10n, entry.playedAt),
              maxLines: 1,
              style: typography.caption.copyWith(
                fontSize: 10.0,
                height: 1.25,
                color: colors.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Penanda kecil di pojok avatar: suara latar yang menemani surah itu.
class _AmbientBadge extends StatelessWidget {
  final AmbientSound sound;

  const _AmbientBadge({required this.sound});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final l10n = context.l10n;

    return Semantics(
      label: l10n.playerAmbientSemantic(ambientSoundLabel(l10n, sound)),
      child: Container(
        width: 22.0,
        height: 22.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // color: colors.accentDeep,
          gradient: qfProgressGradient(isDark: true),
          border: Border.all(color: colors.surface, width: 1.5),
        ),
        child: Icon(ambientSoundIcon(sound), size: 11.0, color: colors.surface),
      ),
    );
  }
}

String _formatRelativeDay(AppLocalizations l10n, DateTime dt) {
  final now = DateTime.now();
  final a = DateTime(dt.year, dt.month, dt.day);
  final b = DateTime(now.year, now.month, now.day);
  final diff = a.difference(b).inDays;
  if (diff == 0) return l10n.playerToday;
  if (diff == -1) return l10n.playerYesterday;
  if (diff == 1) return l10n.playerTomorrow;
  if (diff < 0) return l10n.playerDaysAgo(-diff);
  return l10n.playerDaysAhead(diff);
}
