import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/widgets/reader/qf_animated_saved_icon.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

class QfVerseCard extends StatefulWidget {
  final String verseNumber;
  final String arabicText;
  final String? tajweedText;
  final bool showTajweed;
  final String translation;
  final String? latinTransliteration;
  final List<WordItem> words;
  final List<AudioSegment> audioSegments;
  final int? activeWordPosition;
  final bool isPlaying;
  final bool isActive;
  final bool isBookmarked;
  final bool isFavorite;
  final bool showTranslation;
  final bool showTransliteration;
  final bool isInteractive;
  final bool showBottomBorder;
  final String? arabicFontFamily;
  final double? arabicFontSize;
  final VoidCallback? onPlayPressed;
  final VoidCallback? onBookmarkPressed;
  final VoidCallback? onFavoritePressed;

  /// Posisi audio saat ini (relatif terhadap awal audio ayat). Dipakai untuk
  /// menyelaraskan awal sapuan flowing word dengan bacaan.
  final Duration audioPosition;

  /// Dipanggil dengan posisi global kata yang sedang diputar setelah frame
  /// selesai, supaya reader bisa menggulir mengikuti kata di ayat panjang.
  final ValueChanged<Rect>? onActiveWordRect;

  /// Dipanggil dengan posisi global seluruh kartu saat ayat ini aktif, dipakai
  /// reader untuk menempatkan awal ayat (tengah layar atau paling atas).
  final ValueChanged<Rect>? onActiveVerseRect;

  const QfVerseCard({
    super.key,
    required this.verseNumber,
    required this.arabicText,
    this.tajweedText,
    this.showTajweed = false,
    required this.translation,
    this.latinTransliteration,
    this.words = const [],
    this.audioSegments = const [],
    this.activeWordPosition,
    this.isPlaying = false,
    this.isActive = false,
    this.isBookmarked = false,
    this.isFavorite = false,
    this.showTranslation = true,
    this.showTransliteration = false,
    this.isInteractive = true,
    this.showBottomBorder = true,
    this.arabicFontFamily,
    this.arabicFontSize,
    this.onPlayPressed,
    this.onBookmarkPressed,
    this.onFavoritePressed,
    this.onActiveWordRect,
    this.onActiveVerseRect,
    this.audioPosition = Duration.zero,
  });

  @override
  State<QfVerseCard> createState() => _QfVerseCardState();
}

class _QfVerseCardState extends State<QfVerseCard> {
  late bool _isBookmarked;
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.isBookmarked;
    _isFavorite = widget.isFavorite;
  }

  @override
  void didUpdateWidget(covariant QfVerseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isBookmarked = widget.isBookmarked;
    _isFavorite = widget.isFavorite;
  }

  /// Umpan balik taktil + mulai/hentikan audio. Dipakai tap kartu dan tombol
  /// play di header kartu supaya keduanya terasa sama.
  void _handlePlayPressed() {
    HapticFeedback.selectionClick();
    widget.onPlayPressed?.call();
  }

  /// Ketuk dua kali di kartu ayat = tandai/lepas favorit, sama seperti tombol
  /// love.
  void _handleFavoriteDoubleTap() {
    if (widget.onFavoritePressed == null) return;
    HapticFeedback.mediumImpact();
    setState(() => _isFavorite = !_isFavorite);
    widget.onFavoritePressed!();
  }

  Widget _buildArabicContent(
    BuildContext context,
    TextStyle arabicStyle,
    QurafyColors colors,
  ) {
    final tajweedText = widget.tajweedText;
    if (widget.showTajweed && tajweedText != null && tajweedText.isNotEmpty) {
      return QfTajweedText(
        tajweedText: tajweedText,
        fallbackText: widget.arabicText,
        baseStyle: arabicStyle,
        colors: colors,
        tajweedColors: context.tajweedColors,
      );
    }

    if (widget.words.isNotEmpty) {
      final currentPos = (widget.isActive && widget.activeWordPosition != null)
          ? widget.activeWordPosition
          : null;

      return Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: widget.words.asMap().entries.map((entry) {
            final index = entry.key;
            final word = entry.value;
            final isCurrent = currentPos != null && currentPos == word.position;
            final isPast = currentPos != null && word.position < currentPos;

            Duration? segmentDuration;
            double startProgress = 0.0;
            if (isCurrent && widget.audioSegments.isNotEmpty) {
              for (final s in widget.audioSegments) {
                if (s.wordPosition == word.position) {
                  if (s.endMs > s.startMs) {
                    segmentDuration = Duration(
                      milliseconds: s.endMs - s.startMs,
                    );
                    final elapsedMs =
                        widget.audioPosition.inMilliseconds - s.startMs;
                    if (elapsedMs > 0) {
                      startProgress = (elapsedMs / (s.endMs - s.startMs)).clamp(
                        0.0,
                        0.95,
                      );
                    }
                  }
                  break;
                }
              }
            }

            final Widget wordWidget = QfFlowingWord(
              key: ValueKey(
                'word_${widget.verseNumber}_${word.position}_$index',
              ),
              text: word.textForFont(widget.arabicFontFamily),
              isCurrent: isCurrent,
              isPast: isPast,
              duration: segmentDuration,
              startProgress: startProgress,
              baseStyle: arabicStyle,
              colors: colors,
            );

            if (isCurrent && widget.onActiveWordRect != null) {
              return _ActiveRectReporter(
                key: wordWidget.key,
                onReport: widget.onActiveWordRect!,
                child: wordWidget,
              );
            }

            return wordWidget;
          }).toList(),
        ),
      );
    }

    return Text(
      widget.arabicText,
      style: arabicStyle,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final arabicStyle = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: widget.arabicFontFamily,
      fontSize: widget.arabicFontSize,
      color: colors.ink,
    );

    final cardBgColor = widget.isActive
        ? colors.accent.withValues(alpha: 0.04)
        : colors.paper;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(
        vertical: QurafySpacing.space6,
        horizontal: QurafySpacing.space2,
      ),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: widget.isActive ? BorderRadius.circular(12) : null,
        border: widget.showBottomBorder
            ? Border(
                bottom: BorderSide(
                  color: widget.isActive
                      ? colors.accent.withValues(alpha: 0.3)
                      : colors.edgeSoft,
                  width: 1.0,
                ),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Verse number chip & Interactive actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              QfChip(label: widget.verseNumber, shape: QfChipShape.square),
              if (widget.isInteractive)
                Row(
                  children: [
                    if (widget.onPlayPressed != null)
                      IconButton(
                        icon: Icon(
                          widget.isPlaying
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 22,
                          color: widget.isPlaying
                              ? colors.accent
                              : colors.muted,
                        ),
                        onPressed: _handlePlayPressed,
                      ),
                    if (widget.onFavoritePressed != null)
                      IconButton(
                        icon: QfAnimatedSavedIcon(
                          type: QfSavedIconType.favorite,
                          isActive: _isFavorite,
                          size: 22.0,
                          activeColor: const Color(0xFFFB7185),
                          inactiveColor: colors.muted,
                        ),
                        onPressed: () {
                          setState(() {
                            _isFavorite = !_isFavorite;
                          });
                          widget.onFavoritePressed!();
                        },
                      ),
                    if (widget.onBookmarkPressed != null)
                      IconButton(
                        icon: QfAnimatedSavedIcon(
                          type: QfSavedIconType.bookmark,
                          isActive: _isBookmarked,
                          size: 20.0,
                          activeColor: colors.accent,
                          inactiveColor: colors.muted,
                        ),
                        onPressed: () {
                          widget.onBookmarkPressed!();
                        },
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Arabic Text (Structured with QfFlowingWord)
          Container(
            width: double.infinity,
            alignment: Alignment.centerRight,
            child: _buildArabicContent(context, arabicStyle, colors),
          ),

          // Latin Transliteration Text
          if (widget.showTransliteration &&
              widget.latinTransliteration != null &&
              widget.latinTransliteration!.isNotEmpty) ...[
            const SizedBox(height: QurafySpacing.space3),
            Text(
              widget.latinTransliteration!,
              style: typography.body.copyWith(
                color: colors.ink.withValues(alpha: 0.70),
                fontSize: 14.0,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ],

          // Translation Text (Relaxed leading)
          if (widget.showTranslation && widget.translation.isNotEmpty) ...[
            const SizedBox(height: QurafySpacing.space3),
            Text(
              widget.translation,
              style: typography.body.copyWith(
                color: colors.ink.withValues(alpha: 0.85),
                fontSize: 15.0,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );

    // Tap kartu memutar/menghentikan ayat; ketuk dua kali menandai favorit.
    // Tombol di dalam kartu (play, favorit, bookmark) tetap menang lewat
    // gesture arena.
    Widget result = card;
    if (widget.isInteractive &&
        (widget.onPlayPressed != null || widget.onFavoritePressed != null)) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPlayPressed != null ? _handlePlayPressed : null,
        onDoubleTap: widget.onFavoritePressed != null
            ? _handleFavoriteDoubleTap
            : null,
        child: card,
      );
    }

    if (widget.isActive && widget.onActiveVerseRect != null) {
      return _ActiveRectReporter(
        onReport: widget.onActiveVerseRect!,
        child: result,
      );
    }

    return result;
  }
}

/// Pelapor posisi global elemen aktif, sekali per frame setelah layout selesai.
///
/// Dipakai reader untuk menggulir mengikuti kata yang sedang diputar dan
/// menempatkan awal ayat. Sengaja memakai state lokal, bukan [GlobalKey],
/// supaya tidak bentrok dengan daur hidup elemen daftar.
class _ActiveRectReporter extends StatefulWidget {
  final ValueChanged<Rect> onReport;
  final Widget child;

  const _ActiveRectReporter({
    super.key,
    required this.onReport,
    required this.child,
  });

  @override
  State<_ActiveRectReporter> createState() => _ActiveRectReporterState();
}

class _ActiveRectReporterState extends State<_ActiveRectReporter> {
  @override
  void initState() {
    super.initState();
    _scheduleReport();
  }

  @override
  void didUpdateWidget(covariant _ActiveRectReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleReport();
  }

  void _scheduleReport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) return;
      widget.onReport(box.localToGlobal(Offset.zero) & box.size);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
