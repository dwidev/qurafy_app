import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/player_track.dart';
import 'player_progress_bar.dart';

/// Daftar track yang akan diputar setelah track aktif.
class PlayerQueueList extends StatelessWidget {
  final List<PlayerTrack> queue;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const PlayerQueueList({
    super.key,
    required this.queue,
    required this.currentIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final upNext = queue.skip(currentIndex + 1).take(4).toList();
    if (upNext.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < upNext.length; i++)
          _QueueRow(
            track: upNext[i],
            showDivider: i != upNext.length - 1,
            onTap: () => onSelected(currentIndex + 1 + i),
          ),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  final PlayerTrack track;
  final bool showDivider;
  final VoidCallback onTap;

  const _QueueRow({
    required this.track,
    required this.showDivider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        decoration: BoxDecoration(
          border: showDivider
              ? Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0))
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40.0,
              height: 40.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${track.surah.number}',
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.surah.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    '${track.surah.translation} • ${context.l10n.playerAyahCount(track.surah.totalVerses)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              formatPlayerTime(track.duration),
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
