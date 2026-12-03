import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

class ReadyToReadSheet extends StatelessWidget {
  final String title;
  final int totalVerses;
  final bool isKhatamMode;
  final bool isResume;
  final int? startVerse;
  final int? endVerse;
  final int? remainingVerses;
  final VoidCallback onStart;

  const ReadyToReadSheet({
    super.key,
    required this.title,
    required this.totalVerses,
    this.isKhatamMode = false,
    this.isResume = false,
    this.startVerse,
    this.endVerse,
    this.remainingVerses,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isDark = context.theme.brightness == Brightness.dark;

    final sheetTitle = isResume
        ? l10n.readReadyResumeTitle
        : (isKhatamMode
              ? l10n.readReadyKhatamTitle
              : l10n.readReadyDefaultTitle);

    final sheetSubtitle = isResume
        ? (startVerse != null && endVerse != null
              ? l10n.readReadyResumeRangeSubtitle(startVerse!, endVerse!)
              : l10n.readReadyResumeDefaultSubtitle)
        : (isKhatamMode
              ? l10n.readReadyKhatamSubtitle
              : l10n.readReadyDefaultSubtitle);

    final summarySubtitle = isResume
        ? (startVerse != null && endVerse != null
              ? l10n.readReadySummaryRangeRemaining(
                  startVerse!,
                  endVerse!,
                  remainingVerses ?? (endVerse! - startVerse! + 1),
                )
              : l10n.readReadySummaryRemaining(remainingVerses ?? totalVerses))
        : l10n.readReadySummaryTotal(totalVerses);

    final buttonLabel = isResume
        ? l10n.readContinueReading
        : l10n.readStartReading;

    return PopScope(
      canPop: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space2,
          QurafySpacing.space4,
          QurafySpacing.space6,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),

            // Target Icon Badge
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isDark ? colors.edgeSoft : colors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isResume
                    ? LucideIcons.bookmarkCheck
                    : (isKhatamMode
                          ? LucideIcons.target
                          : LucideIcons.bookOpen),
                color: colors.accent,
                size: 26,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),

            // Title
            Text(
              sheetTitle,
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 20,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: QurafySpacing.space2),

            // Subtitle
            Text(
              sheetSubtitle,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: QurafySpacing.space4),

            // Target Summary Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.edge, width: 0.5),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.fileText, color: colors.accent, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          summarySubtitle,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: QurafySpacing.space6),

            // Action Button
            QfButton(
              onPressed: () {
                Navigator.pop(context);
                onStart();
              },
              variant: QfButtonVariant.dark,
              size: QfButtonSize.lg,
              expand: true,
              label: buttonLabel,
            ),
          ],
        ),
      ),
    );
  }
}
