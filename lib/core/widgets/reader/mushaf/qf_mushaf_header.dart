import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../design_system/ramadan_brand.dart';
import '../../../design_system/ramadan_theme.dart';
import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';
import '../qf_reciter_audio_avatar.dart';

/// Header reader mushaf.
///
/// Mode global cukup mengirim [surahName], [surahNameArabic], [pageNumber], dan
/// [juzNumber]. Mode plan (khatam) menambahkan [timerText] / [onToggleTimer]
/// untuk menampilkan timer sesi serta [targetTitle] untuk pita "TARGET JADWAL"
/// di bawah header.
class QfMushafHeader extends StatelessWidget {
  final String surahName;
  final String surahNameArabic;
  final int pageNumber;
  final int juzNumber;
  final VoidCallback onBackPressed;

  /// Timer sesi baca. Bila null, tombol timer tidak ditampilkan.
  final String? timerText;
  final bool isTimerRunning;
  final VoidCallback? onToggleTimer;

  /// Judul target jadwal. Bila null, pita "TARGET JADWAL" tidak ditampilkan.
  final String? targetTitle;

  /// Menampilkan ikon info warna tajwid. Null = ikon tidak ditampilkan
  /// (mis. saat tajwid berwarna sedang mati).
  final VoidCallback? onTajweedInfoPressed;

  /// Menampilkan ikon preferensi bacaan. Null = ikon tidak ditampilkan
  /// (mis. pembaca sesi khatam).
  final VoidCallback? onPreferencesPressed;

  /// Menandakan audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// ID qari yang sedang aktif untuk menampilkan avatar qari.
  final int? reciterId;

  /// Callback saat avatar audio diketuk (mis. menghentikan murottal).
  final VoidCallback? onAudioTap;

  const QfMushafHeader({
    super.key,
    required this.surahName,
    required this.surahNameArabic,
    required this.pageNumber,
    required this.juzNumber,
    required this.onBackPressed,
    this.timerText,
    this.isTimerRunning = true,
    this.onToggleTimer,
    this.targetTitle,
    this.onTajweedInfoPressed,
    this.onPreferencesPressed,
    this.isAudioPlaying = false,
    this.reciterId,
    this.onAudioTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final isMatchingBackdrop =
        (Theme.of(context).brightness == Brightness.dark) ==
        (ThemeData.estimateBrightnessForColor(colors.paper) == Brightness.dark);

    return Container(
      decoration: BoxDecoration(
        color: isRamadan && isMatchingBackdrop
            ? Colors.transparent
            : colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 0.8)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 52,
            padding: EdgeInsets.only(
              left: QurafySpacing.space3,
              right: isRamadan
                  ? RamadanTheme.topOrnamentActionsRightPadding
                  : QurafySpacing.space3,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    LucideIcons.chevronLeft,
                    color: colors.ink,
                    size: 22,
                  ),
                  onPressed: onBackPressed,
                  tooltip: context.l10n.coreBackTooltip,
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: QurafySpacing.space1),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (targetTitle != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              LucideIcons.target,
                              size: 13.0,
                              color: colors.accent,
                            ),
                            const SizedBox(width: 5.0),
                            Flexible(
                              child: Text(
                                targetTitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                  fontSize: 14.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.l10n.coreMushafTargetSubtitle(
                            surahName,
                            juzNumber,
                            pageNumber,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.0,
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                surahName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            if (surahNameArabic.isNotEmpty) ...[
                              const SizedBox(width: QurafySpacing.space2),
                              Flexible(
                                child: Text(
                                  surahNameArabic,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    fontFamily: 'Scheherazade New',
                                    fontFamilyFallback: const [
                                      'Noto Naskh Arabic',
                                      'serif',
                                    ],
                                    fontSize: 15.0,
                                    color: colors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.l10n.coreMushafPageSubtitle(
                            juzNumber,
                            pageNumber,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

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
                            key: const ValueKey('mushaf_audio_avatar'),
                            width: 36.0,
                            height: 36.0,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onAudioTap,
                              child: Center(
                                child: QfReciterAudioAvatar(
                                  reciterId: reciterId!,
                                  isPlaying: true,
                                  size: 28.0,
                                ),
                              ),
                            ),
                          )
                        : (onTajweedInfoPressed != null
                              ? SizedBox(
                                  key: const ValueKey('mushaf_tajweed_info'),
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
                                      tooltip:
                                          context.l10n.coreTajweedGuideTooltip,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('mushaf_empty_slot'),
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
                    tooltip: context.l10n.settingsReaderPreferences,
                    visualDensity: VisualDensity.compact,
                  ),
                if (timerText != null && onToggleTimer != null)
                  InkWell(
                    onTap: onToggleTimer,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isTimerRunning
                              ? colors.accent.withValues(alpha: 0.35)
                              : colors.edgeSoft,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isTimerRunning
                                ? LucideIcons.timer
                                : LucideIcons.pause,
                            size: 13,
                            color: isTimerRunning
                                ? colors.accent
                                : colors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timerText!,
                            style: typography.caption.copyWith(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
