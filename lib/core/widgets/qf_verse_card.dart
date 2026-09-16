import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

class QfVerseCard extends StatefulWidget {
  final String verseNumber;
  final String arabicText;
  final String translation;
  final String? latinTransliteration;
  final List<WordItem> words;
  final int? activeWordPosition;
  final bool isPlaying;
  final bool isActive;
  final bool showTranslation;
  final bool showTransliteration;
  final bool isInteractive;
  final bool showBottomBorder;
  final String? arabicFontFamily;
  final double? arabicFontSize;
  final VoidCallback? onPlayPressed;
  final VoidCallback? onBookmarkPressed;

  const QfVerseCard({
    super.key,
    required this.verseNumber,
    required this.arabicText,
    required this.translation,
    this.latinTransliteration,
    this.words = const [],
    this.activeWordPosition,
    this.isPlaying = false,
    this.isActive = false,
    this.showTranslation = true,
    this.showTransliteration = false,
    this.isInteractive = true,
    this.showBottomBorder = true,
    this.arabicFontFamily,
    this.arabicFontSize,
    this.onPlayPressed,
    this.onBookmarkPressed,
  });

  @override
  State<QfVerseCard> createState() => _QfVerseCardState();
}

class _QfVerseCardState extends State<QfVerseCard> {
  bool _isBookmarked = false;

  Widget _buildArabicContent(
    BuildContext context,
    TextStyle arabicStyle,
    dynamic colors,
  ) {
    if (widget.words.isNotEmpty) {
      return Text.rich(
        TextSpan(
          children: widget.words.map((word) {
            final isHighlighted =
                widget.activeWordPosition != null &&
                widget.activeWordPosition == word.position;

            return TextSpan(
              text: '${word.textUthmani} ',
              style: arabicStyle.copyWith(
                color: isHighlighted ? colors.accent : colors.ink,
                backgroundColor: isHighlighted
                    ? colors.accent.withValues(alpha: 0.15)
                    : Colors.transparent,
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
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
              QfChip(
                label: widget.verseNumber,
                variant: widget.isActive
                    ? QfChipVariant.activeToday
                    : QfChipVariant.neutral,
                shape: QfChipShape.square,
              ),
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
                    IconButton(
                      icon: Icon(
                        _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                        size: 20,
                        color: _isBookmarked ? colors.accent : colors.muted,
                      ),
                      onPressed: () {
                        setState(() {
                          _isBookmarked = !_isBookmarked;
                        });
                        if (widget.onBookmarkPressed != null) {
                          widget.onBookmarkPressed!();
                        }
                      },
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Arabic Text (RTL with Word Highlight support)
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
