import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'button.dart';
import 'chip.dart';

class VerseCard extends StatelessWidget {
  final String verseNumber;
  final String arabicText;
  final String translation;
  final bool isInteractive;
  final bool showBottomBorder;
  final VoidCallback? onPlay;
  final VoidCallback? onTafsir;
  final VoidCallback? onCopy;

  const VerseCard({
    super.key,
    required this.verseNumber,
    required this.arabicText,
    required this.translation,
    this.isInteractive = true,
    this.showBottomBorder = true,
    this.onPlay,
    this.onTafsir,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Opacity(
      opacity: isInteractive ? 1.0 : 0.4,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space6),
        decoration: BoxDecoration(
          color: colors.paper, // Flat card background paper
          border: showBottomBorder
              ? Border(bottom: BorderSide(color: colors.edgeSoft, width: 1))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Verse Number Chip (Neutral variant)
                QurafyChip(
                  label: verseNumber,
                  variant: QurafyChipVariant.neutral,
                  shape: QurafyChipShape.square,
                ),
                const Spacer(),
                // Ghost action buttons
                if (isInteractive) ...[
                  QurafyButton(
                    onPressed: onPlay,
                    variant: QurafyButtonVariant.ghost,
                    size: QurafyButtonSize.sm,
                    icon: Icons.play_arrow_outlined,
                  ),
                  const SizedBox(width: QurafySpacing.space1),
                  QurafyButton(
                    onPressed: onTafsir,
                    variant: QurafyButtonVariant.ghost,
                    size: QurafyButtonSize.sm,
                    icon: Icons.menu_book_outlined,
                  ),
                  const SizedBox(width: QurafySpacing.space1),
                  QurafyButton(
                    onPressed: onCopy,
                    variant: QurafyButtonVariant.ghost,
                    size: QurafyButtonSize.sm,
                    icon: Icons.copy_outlined,
                  ),
                ],
              ],
            ),
            const SizedBox(height: QurafySpacing.space3),
            // Teks Arab (RTL, no letter-spacing)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                arabicText,
                textDirection: TextDirection.rtl,
                style: typography.arabic.copyWith(color: colors.ink),
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            // Terjemahan
            Text(
              translation,
              style: typography.body.copyWith(color: colors.body),
            ),
          ],
        ),
      ),
    );
  }
}
