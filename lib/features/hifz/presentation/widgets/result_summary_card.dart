import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Ringkasan hasil rekaman: komposisi kata benar/dibantu/salah dalam satu
/// batang, angka pendukung, lalu aksi coba lagi atau lanjut.
///
/// Memakai permukaan yang sama dengan dock langkah lain supaya seluruh sesi
/// terasa satu bahan.
class ResultSummaryCard extends StatelessWidget {
  final int correctCount;
  final int helpedCount;
  final int wrongCount;
  final bool practiceMode;
  final VoidCallback onRetry;
  final VoidCallback onContinue;

  const ResultSummaryCard({
    super.key,
    required this.correctCount,
    required this.helpedCount,
    required this.wrongCount,
    required this.practiceMode,
    required this.onRetry,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            practiceMode
                ? context.l10n.hifzPracticeDone
                : context.l10n.hifzResultTitle,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          if (practiceMode)
            Text(
              context.l10n.hifzPracticeNoScore,
              style: typography.body.copyWith(
                color: colors.body,
                fontSize: 13.5,
                height: 1.5,
              ),
            )
          else ...[
            _DistributionBar(
              correctCount: correctCount,
              helpedCount: helpedCount,
              wrongCount: wrongCount,
            ),
            const SizedBox(height: QurafySpacing.space4),
            Row(
              children: [
                _ScoreTile(
                  label: context.l10n.hifzCorrect,
                  value: correctCount,
                  isLead: true,
                ),
                _ScoreTile(label: context.l10n.hifzHelped, value: helpedCount),
                _ScoreTile(label: context.l10n.hifzWrong, value: wrongCount),
              ],
            ),
          ],
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              Expanded(
                child: QfButton(
                  label: context.l10n.commonRetry,
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  onPressed: onRetry,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: QfButton(
                  label: context.l10n.commonContinue,
                  variant: QfButtonVariant.dark,
                  size: QfButtonSize.lg,
                  onPressed: onContinue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Batang komposisi satu baris: porsi kata benar (aksen), dibantu (aksen
/// pudar), dan salah (netral). Angka di bawahnya tetap pembawa makna utama.
class _DistributionBar extends StatelessWidget {
  final int correctCount;
  final int helpedCount;
  final int wrongCount;

  const _DistributionBar({
    required this.correctCount,
    required this.helpedCount,
    required this.wrongCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = correctCount + helpedCount + wrongCount;

    return ClipRRect(
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: SizedBox(
        height: 4.0,
        child: total == 0
            ? ColoredBox(color: colors.edgeSoft)
            : Row(
                children: [
                  if (correctCount > 0)
                    Expanded(
                      flex: correctCount,
                      child: ColoredBox(color: colors.accent),
                    ),
                  if (helpedCount > 0)
                    Expanded(
                      flex: helpedCount,
                      child: ColoredBox(
                        color: colors.accent.withValues(alpha: 0.35),
                      ),
                    ),
                  if (wrongCount > 0)
                    Expanded(
                      flex: wrongCount,
                      child: ColoredBox(color: colors.edge),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ScoreTile extends StatelessWidget {
  final String label;
  final int value;
  final bool isLead;

  const _ScoreTile({
    required this.label,
    required this.value,
    this.isLead = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: typography.heading.copyWith(
              color: isLead ? colors.ink : colors.body,
              fontSize: 20.0,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 1.0),
          Text(
            label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
            ),
          ),
        ],
      ),
    );
  }
}
