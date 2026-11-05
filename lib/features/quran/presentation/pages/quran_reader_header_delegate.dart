import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';

/// Simple collapsing header for free Quran reading (no khatam target, no
/// timer, no progress bar). Only shows the surah name, back button, optional
/// play-all, and settings.
///
/// This is the counterpart to [KhatamReaderHeaderDelegate] for readers
/// without a [ReadingSessionController] (e.g. plain surah browsing).
class QuranReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final double statusBarHeight;
  final VoidCallback onBackPressed;
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onPlayAllPressed;
  final bool isPlayingAll;

  const QuranReaderHeaderDelegate({
    required this.surahName,
    required this.statusBarHeight,
    required this.onBackPressed,
    this.onSettingsPressed,
    this.onPlayAllPressed,
    this.isPlayingAll = false,
  });

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => minExtent;

  @override
  bool shouldRebuild(covariant QuranReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.onPlayAllPressed != onPlayAllPressed ||
        oldDelegate.isPlayingAll != isPlayingAll;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Stack(
        children: [
          // Back Button
          Positioned(
            top: statusBarHeight + 4,
            left: 4,
            child: IconButton(
              icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 24),
              onPressed: onBackPressed,
            ),
          ),

          // Surah Name (centered)
          Positioned(
            top: statusBarHeight + 16,
            left: 56,
            right: 96,
            child: Center(
              child: Text(
                surahName,
                style: typography.fontVoice.copyWith(
                  color: colors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          // Optional Play / Pause-All Button (audio-enabled readers only)
          if (onPlayAllPressed != null)
            Positioned(
              top: statusBarHeight + 4,
              right: 44,
              child: IconButton(
                icon: Icon(
                  isPlayingAll ? LucideIcons.pause : LucideIcons.play,
                  color: isPlayingAll ? colors.accent : colors.ink,
                  size: 20,
                ),
                tooltip: isPlayingAll ? 'Jeda Audio' : 'Putar Surah',
                onPressed: onPlayAllPressed,
              ),
            ),

          // Settings Button
          Positioned(
            top: statusBarHeight + 4,
            right: 4,
            child: IconButton(
              icon: Icon(
                LucideIcons.slidersHorizontal,
                color: colors.ink,
                size: 20,
              ),
              tooltip: 'Preferensi Bacaan',
              onPressed:
                  onSettingsPressed ??
                  () => context.push(AppRouter.readerPreferencesPath),
            ),
          ),
        ],
      ),
    );
  }
}
