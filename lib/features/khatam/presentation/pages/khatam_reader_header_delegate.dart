import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../../../core/widgets/reader/qf_reciter_audio_avatar.dart';

/// Collapsing header for the khatam reader: back button, the target surah
/// title, a live timer pill, and a progress bar — all of which animate between
/// expanded and collapsed states as the sliver shrinks.
class KhatamReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final bool isFocusMode;
  final double statusBarHeight;
  final String timerText;

  /// Timer sesi sedang dijeda (mis. saat audio ayat diputar). Pil waktu
  /// berubah jadi abu dengan ikon jeda, bukan hijau berdenyut.
  final bool isTimerPaused;
  final int currentVerseNumber;
  final int totalVersesCount;
  final double progressFraction;
  final VoidCallback onBackPressed;

  /// Menampilkan ikon info warna tajwid di kanan header. Null = ikon
  /// disembunyikan (mis. saat tajwid berwarna sedang mati).
  final VoidCallback? onTajweedInfoPressed;

  /// Menampilkan ikon preferensi bacaan di kanan header. Null = ikon
  /// disembunyikan.
  final VoidCallback? onPreferencesPressed;

  /// Menandakan audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// ID qari yang sedang aktif untuk menampilkan avatar qari.
  final int? reciterId;

  /// Callback saat avatar audio diketuk (mis. menghentikan murottal).
  final VoidCallback? onAudioTap;

  const KhatamReaderHeaderDelegate({
    required this.surahName,
    required this.isFocusMode,
    required this.statusBarHeight,
    required this.timerText,
    this.isTimerPaused = false,
    required this.currentVerseNumber,
    required this.totalVersesCount,
    required this.progressFraction,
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
  double get maxExtent => minExtent + 110.0;

  @override
  bool shouldRebuild(covariant KhatamReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.isFocusMode != isFocusMode ||
        oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.timerText != timerText ||
        oldDelegate.isTimerPaused != isTimerPaused ||
        oldDelegate.currentVerseNumber != currentVerseNumber ||
        oldDelegate.totalVersesCount != totalVersesCount ||
        oldDelegate.progressFraction != progressFraction ||
        oldDelegate.onTajweedInfoPressed != onTajweedInfoPressed ||
        oldDelegate.onPreferencesPressed != onPreferencesPressed ||
        oldDelegate.isAudioPlaying != isAudioPlaying ||
        oldDelegate.reciterId != reciterId ||
        (oldDelegate.onAudioTap != null) != (onAudioTap != null);
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final t = maxExtent > minExtent
        ? ((shrinkOffset) / (maxExtent - minExtent)).clamp(0.0, 1.0)
        : 0.0;

    final pctCompleted = (progressFraction * 100).toInt();
    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final headerColor = isRamadan && shrinkOffset <= 0.5 && !overlapsContent
        ? Colors.transparent
        : colors.paper;

    return Container(
      decoration: BoxDecoration(
        color: headerColor,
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

          Positioned(
            top: statusBarHeight + 18,
            left: 56,
            right: isRamadan
                ? RamadanTheme.topOrnamentActionsRightPadding
                : 56.0,
            child: Center(
              child: Opacity(
                opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
                child: Text(
                  l10n.khatamReaderModeBadge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),

          // Collapsing / Sliding Target Title
          Positioned(
            left: _lerp(72, 56, t),
            top: _lerp(minExtent + 25, statusBarHeight + 18, t),
            child: Text(
              surahName,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
                fontSize: _lerp(16, 14, t),
              ),
            ),
          ),

          // Left Target Icon & "TARGET HARI INI" Label (Expanded only)
          Positioned(
            left: 16,
            top: minExtent + 12,
            child: Opacity(
              opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(LucideIcons.target, color: colors.faint, size: 20),
              ),
            ),
          ),
          Positioned(
            left: 72,
            top: minExtent + 11,
            child: Opacity(
              opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
              child: Text(
                l10n.khatamReaderTodayTargetUpper,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.0,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),

          Positioned(
            right: isRamadan
                ? _lerp(16.0, RamadanTheme.topOrnamentActionsRightPadding, t)
                : 16.0,
            top: _lerp(minExtent + 12, statusBarHeight + 9, t),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onPreferencesPressed != null) ...[
                  Opacity(
                    opacity: (0.0 + t * 2.0).clamp(0.0, 1.0),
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
                      child: !isAudioPlaying
                          ? IconButton(
                              icon: Icon(
                                LucideIcons.slidersHorizontal,
                                color: colors.ink,
                                size: 17.0,
                              ),
                              onPressed: onPreferencesPressed,
                              tooltip: l10n.khatamReaderPreferencesTooltip,
                              visualDensity: VisualDensity.compact,
                            )
                          : SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(width: 4.0),
                ],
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
                            key: const ValueKey('khatam_audio_avatar'),
                            width: 36.0,
                            height: 36.0,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onAudioTap,
                              child: Center(
                                child: QfReciterAudioAvatar(
                                  reciterId: reciterId!,
                                  isPlaying: true,
                                  size: 30.0,
                                ),
                              ),
                            ),
                          )
                        : (onTajweedInfoPressed != null
                              ? SizedBox(
                                  key: const ValueKey('khatam_tajweed_info'),
                                  width: 36.0,
                                  height: 36.0,
                                  child: Center(
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 36.0,
                                        minHeight: 36.0,
                                      ),
                                      icon: Icon(
                                        LucideIcons.info,
                                        color: colors.muted,
                                        size: 20.0,
                                      ),
                                      onPressed: onTajweedInfoPressed,
                                      tooltip: l10n.khatamReaderTajweedTooltip,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('khatam_empty_slot'),
                                )),
                  ),
                ),
                Transform.scale(
                  scale: _lerp(1.0, 0.85, t),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isTimerPaused)
                          Icon(LucideIcons.pause, size: 10, color: colors.muted)
                        else
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        const SizedBox(width: 6),
                        Text(
                          timerText,
                          style: typography.caption.copyWith(
                            color: isTimerPaused ? colors.muted : colors.ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Progress Bar: transitions smoothly with TweenAnimationBuilder
          Positioned(
            left: _lerp(16, 0, t),
            right: _lerp(16, 0, t),
            top: _lerp(minExtent + 64, minExtent - _lerp(6, 3, t), t),
            child: Container(
              height: _lerp(6, 3, t),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  t > 0.8 ? 0 : QurafySpacing.radiusPill,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: progressFraction),
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                builder: (context, animatedValue, _) {
                  return QfProgressBar(
                    value: animatedValue,
                    height: _lerp(6, 3, t),
                    borderRadius: BorderRadius.circular(
                      t > 0.8 ? 0 : QurafySpacing.radiusPill,
                    ),
                  );
                },
              ),
            ),
          ),

          // Progress Labels below Progress Bar (Expanded only)
          Positioned(
            left: 16,
            right: 16,
            top: minExtent + 80,
            child: Opacity(
              opacity: (1.0 - t * 3.0).clamp(0.0, 1.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.khatamReaderVerseProgress(
                      currentVerseNumber,
                      totalVersesCount,
                    ),
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                    ),
                  ),
                  Text(
                    l10n.khatamReaderPercentCompleted(pctCompleted),
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
