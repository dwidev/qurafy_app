import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/reader/qf_reciter_audio_avatar.dart';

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

  /// Menandakan audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// ID qari yang sedang aktif untuk menampilkan avatar qari.
  final int? reciterId;

  /// Callback saat avatar audio diketuk (mis. menghentikan murottal).
  final VoidCallback? onAudioTap;

  const QuranReaderHeaderDelegate({
    required this.surahName,
    required this.statusBarHeight,
    required this.onBackPressed,
    this.onTajweedInfoPressed,
    this.onPreferencesPressed,
    this.isAudioPlaying = false,
    this.reciterId,
    this.onAudioTap,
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
        oldDelegate.onPreferencesPressed != onPreferencesPressed ||
        oldDelegate.isAudioPlaying != isAudioPlaying ||
        oldDelegate.reciterId != reciterId ||
        (oldDelegate.onAudioTap != null) != (onAudioTap != null);
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;
    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final headerColor = isRamadan && !overlapsContent
        ? Colors.transparent
        : colors.paper;
    final hasSecondarySlot =
        (isAudioPlaying && reciterId != null) || onTajweedInfoPressed != null;
    final actionSlotWidth =
        (hasSecondarySlot ? 40.0 : 0.0) +
        (onPreferencesPressed != null ? 48.0 : 0.0);
    final actionsRight = isRamadan
        ? RamadanTheme.topOrnamentActionsRightPadding
        : 4.0;
    final titleRight = isRamadan ? actionsRight + actionSlotWidth + 4.0 : 56.0;

    return Container(
      decoration: BoxDecoration(
        color: headerColor,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Stack(
        children: [
          Positioned(
            top: statusBarHeight + 4,
            left: 4,
            child: IconButton(
              icon: Icon(
                LucideIcons.chevronLeft,
                color: colors.ink,
                size: 24.0,
              ),
              onPressed: onBackPressed,
            ),
          ),

          Positioned(
            top: statusBarHeight + 16,
            left: 56,
            right: titleRight,
            child: Center(
              child: Text(
                surahName,
                style: typography.fontVoice.copyWith(
                  color: colors.ink,
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          Positioned(
            top: statusBarHeight + 4,
            right: actionsRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.75,
                            end: 1.0,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: isAudioPlaying && reciterId != null
                        ? SizedBox(
                            key: const ValueKey('verse_audio_avatar'),
                            width: 40.0,
                            height: 40.0,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onAudioTap,
                              child: Center(
                                child: QfReciterAudioAvatar(
                                  reciterId: reciterId!,
                                  isPlaying: true,
                                  size: 32.0,
                                ),
                              ),
                            ),
                          )
                        : (onTajweedInfoPressed != null
                              ? SizedBox(
                                  key: const ValueKey('verse_tajweed_info'),
                                  width: 40.0,
                                  height: 40.0,
                                  child: Center(
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 40.0,
                                        minHeight: 40.0,
                                      ),
                                      icon: Icon(
                                        LucideIcons.info,
                                        color: colors.muted,
                                        size: 20.0,
                                      ),
                                      onPressed: onTajweedInfoPressed,
                                      tooltip:
                                          context.l10n.quranTajweedGuideTooltip,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('verse_empty_slot'),
                                )),
                  ),
                ),
                if (onPreferencesPressed != null)
                  IconButton(
                    icon: Icon(
                      LucideIcons.slidersHorizontal,
                      color: colors.ink,
                      size: 20.0,
                    ),
                    onPressed: onPreferencesPressed,
                    tooltip: context.l10n.quranReaderPreferencesTooltip,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
