import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';

class QfAudioPlayerBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;
  final ValueChanged<double>? onSeek;

  const QfAudioPlayerBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isPlaying,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
    this.onSeek,
  });

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final double progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Slim Progress Indicator
            Container(
              height: 2.5,
              width: double.infinity,
              color: colors.edgeSoft,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(color: colors.accent),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
              child: Row(
                children: [
                  // Animated waveform / audio icon avatar
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isPlaying ? colors.accentSoft : colors.edgeSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isPlaying ? LucideIcons.volume2 : LucideIcons.volumeX,
                      size: 18,
                      color: isPlaying ? colors.accent : colors.muted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Title, Surah info, & duration timestamp
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.0,
                            color: colors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                subtitle,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 11.0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (duration.inSeconds > 0) ...[
                              Text(
                                ' • ${_formatDuration(position)} / ${_formatDuration(duration)}',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Compact Modern Controls
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Previous button
                      IconButton(
                        icon: Icon(
                          LucideIcons.skipBack,
                          size: 16,
                          color: colors.ink,
                        ),
                        onPressed: onPrevious,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        splashRadius: 16,
                      ),
                      const SizedBox(width: 4),
                      // Primary Play / Pause Pill Button
                      GestureDetector(
                        onTap: onPlayPause,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: colors.accent,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: isBuffering
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      colors.onAccent,
                                    ),
                                  ),
                                )
                              : Icon(
                                  isPlaying
                                      ? LucideIcons.pause
                                      : LucideIcons.play,
                                  size: 18,
                                  color: colors.onAccent,
                                ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Next button
                      IconButton(
                        icon: Icon(
                          LucideIcons.skipForward,
                          size: 16,
                          color: colors.ink,
                        ),
                        onPressed: onNext,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        splashRadius: 16,
                      ),
                      const SizedBox(width: 6),
                      // Close button
                      IconButton(
                        icon: Icon(
                          LucideIcons.x,
                          size: 15,
                          color: colors.faint,
                        ),
                        onPressed: onClose,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 24,
                          minHeight: 24,
                        ),
                        splashRadius: 14,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
