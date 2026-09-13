import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QfVerseCard extends StatefulWidget {
  final String verseNumber;
  final String arabicText;
  final String translation;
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
  bool _isPlaying = false;
  bool _isBookmarked = false;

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

    return Container(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space6),
      decoration: BoxDecoration(
        color: colors.paper,
        border: widget.showBottomBorder
            ? Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0))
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
                variant: QfChipVariant.neutral,
                shape: QfChipShape.square,
              ),
              if (widget.isInteractive)
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        size: 20,
                        color: _isPlaying ? colors.accent : colors.muted,
                      ),
                      onPressed: () {
                        setState(() {
                          _isPlaying = !_isPlaying;
                        });
                        if (widget.onPlayPressed != null) {
                          widget.onPlayPressed!();
                        }
                      },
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

          // Arabic Text (RTL)
          Container(
            width: double.infinity,
            alignment: Alignment.centerRight,
            child: Text(
              widget.arabicText,
              style: arabicStyle,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Translation Text (Relaxed leading)
          Text(
            widget.translation,
            style: typography.body.copyWith(
              color: colors.ink.withValues(alpha: 0.82),
              fontSize: 15.0,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
