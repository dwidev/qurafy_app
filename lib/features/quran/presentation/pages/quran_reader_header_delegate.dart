import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

/// Simple collapsing header for free Quran reading (no khatam target, no
/// timer, no progress bar). Only shows the surah name and back button.
///
/// This is the counterpart to [KhatamReaderHeaderDelegate] for readers
/// without a [ReadingSessionController] (e.g. plain surah browsing).
class QuranReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final double statusBarHeight;
  final VoidCallback onBackPressed;

  /// Menampilkan ikon info warna tajwid di kanan header. Null = ikon
  /// disembunyikan (mis. saat tajwid berwarna sedang mati).
  final VoidCallback? onTajweedInfoPressed;

  /// Menampilkan ikon preferensi bacaan di kanan header. Null = ikon
  /// disembunyikan (mis. pembaca sesi khatam).
  final VoidCallback? onPreferencesPressed;

  const QuranReaderHeaderDelegate({
    required this.surahName,
    required this.statusBarHeight,
    required this.onBackPressed,
    this.onTajweedInfoPressed,
    this.onPreferencesPressed,
  });

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => minExtent;

  @override
  bool shouldRebuild(covariant QuranReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.onTajweedInfoPressed != onTajweedInfoPressed ||
        oldDelegate.onPreferencesPressed != onPreferencesPressed;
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
            right: 56,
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

          if (onTajweedInfoPressed != null || onPreferencesPressed != null)
            Positioned(
              top: statusBarHeight + 4,
              right: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onTajweedInfoPressed != null)
                    IconButton(
                      icon: Icon(
                        LucideIcons.info,
                        color: colors.muted,
                        size: 22,
                      ),
                      onPressed: onTajweedInfoPressed,
                      tooltip: 'Panduan warna tajwid',
                    ),
                  if (onPreferencesPressed != null)
                    IconButton(
                      icon: Icon(
                        LucideIcons.slidersHorizontal,
                        color: colors.ink,
                        size: 20,
                      ),
                      onPressed: onPreferencesPressed,
                      tooltip: 'Preferensi bacaan',
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
