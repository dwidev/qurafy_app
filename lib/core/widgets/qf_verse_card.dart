import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

class QfVerseCard extends StatefulWidget {
  final String verseNumber;
  final String arabicText;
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

  const QfVerseCard({
    super.key,
    required this.verseNumber,
    required this.arabicText,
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

  Widget _buildArabicContent(
    BuildContext context,
    TextStyle arabicStyle,
    QurafyColors colors,
  ) {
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
            if (isCurrent && widget.audioSegments.isNotEmpty) {
              for (final s in widget.audioSegments) {
                if (s.wordPosition == word.position) {
                  if (s.endMs > s.startMs) {
                    segmentDuration = Duration(
                      milliseconds: s.endMs - s.startMs,
                    );
                  }
                  break;
                }
              }
            }

            return QfFlowingWord(
              key: ValueKey(
                'word_${widget.verseNumber}_${word.position}_$index',
              ),
              text: word.textForFont(widget.arabicFontFamily),
              isCurrent: isCurrent,
              isPast: isPast,
              duration: segmentDuration,
              baseStyle: arabicStyle,
              colors: colors,
            );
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

    final arabicStyle =
        widget.arabicFontFamily != null || widget.arabicFontSize != null
        ? QurafyTypography.getArabicTextStyle(
            fontFamilyKey: widget.arabicFontFamily,
            fontSize: widget.arabicFontSize,
            color: colors.ink,
          )
        : typography.arabic.copyWith(color: colors.ink);

    final cardBgColor = widget.isActive
        ? colors.accent.withValues(alpha: 0.04)
        : colors.paper;

    return AnimatedContainer(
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
                        onPressed: widget.onPlayPressed,
                      ),
                    if (widget.onFavoritePressed != null)
                      IconButton(
                        icon: Icon(
                          _isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color: _isFavorite
                              ? const Color(0xFFFB7185) // Soft pink heart
                              : colors.muted,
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
                        icon: Icon(
                          _isBookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          size: 20,
                          color: _isBookmarked ? colors.accent : colors.muted,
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
  }
}
