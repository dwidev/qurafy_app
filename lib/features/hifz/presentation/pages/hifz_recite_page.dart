import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../hifz_demo_data.dart';

enum _ReciteStage { idle, recording, result }

/// Uji tilawah dengan koreksi suara.
///
/// shortcut: rekaman & penilaian disimulasikan — hasil memakai [hifzDemoWords].
/// Saat integrasi, stage `recording` memicu perekam lalu mengirim audio ke API
/// koreksi (lihat `docs/hifz-memorization.md` §4.3).
class HifzRecitePage extends StatefulWidget {
  final String title;
  final int ayah;

  const HifzRecitePage({super.key, required this.title, this.ayah = 1});

  @override
  State<HifzRecitePage> createState() => _HifzRecitePageState();
}

class _HifzRecitePageState extends State<HifzRecitePage> {
  _ReciteStage _stage = _ReciteStage.idle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.l10n.hifzRecitePageTitle,
          style: typo.heading.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 18.0,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          child: Column(
            children: [
              QfSectionLabel(
                _stage == _ReciteStage.result
                    ? context.l10n.hifzReciteHeaderResult(
                        widget.title,
                        widget.ayah,
                      )
                    : context.l10n.hifzReciteHeaderTarget(
                        widget.title,
                        widget.ayah,
                      ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Expanded(child: _buildBody(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_stage) {
      case _ReciteStage.idle:
        return _IdleView(
          onStart: () => setState(() => _stage = _ReciteStage.recording),
        );
      case _ReciteStage.recording:
        return _RecordingView(
          onStop: () => setState(() => _stage = _ReciteStage.result),
          onCancel: () => setState(() => _stage = _ReciteStage.idle),
        );
      case _ReciteStage.result:
        return _ResultView(
          ayah: widget.ayah,
          onRetry: () => setState(() => _stage = _ReciteStage.idle),
        );
    }
  }
}

class _IdleView extends StatelessWidget {
  final VoidCallback onStart;

  const _IdleView({required this.onStart});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          context.l10n.hifzReciteIdle,
          textAlign: TextAlign.center,
          style: typo.body.copyWith(color: colors.muted, fontSize: 14.0),
        ),
        const SizedBox(height: QurafySpacing.space6),
        _MicButton(recording: false, onTap: onStart),
        const SizedBox(height: QurafySpacing.space4),
        Text(
          context.l10n.hifzRecordRecitation,
          style: typo.label.copyWith(color: colors.ink, fontSize: 13.0),
        ),
      ],
    );
  }
}

class _RecordingView extends StatelessWidget {
  final VoidCallback onStop;
  final VoidCallback onCancel;

  const _RecordingView({required this.onStop, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          context.l10n.hifzListening,
          style: typo.body.copyWith(
            color: colors.accent,
            fontWeight: FontWeight.w600,
            fontSize: 15.0,
          ),
        ),
        const SizedBox(height: QurafySpacing.space6),
        _MicButton(recording: true, onTap: onStop),
        const SizedBox(height: QurafySpacing.space4),
        Text(
          context.l10n.hifzTapToFinish,
          style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
        ),
        const SizedBox(height: QurafySpacing.space4),
        QfButton(
          label: context.l10n.commonCancel,
          variant: QfButtonVariant.ghost,
          size: QfButtonSize.sm,
          onPressed: onCancel,
        ),
      ],
    );
  }
}

class _MicButton extends StatelessWidget {
  final bool recording;
  final VoidCallback onTap;

  const _MicButton({required this.recording, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 96.0,
        height: 96.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: recording ? colors.accent : colors.surface,
          border: Border.all(
            color: recording ? colors.accent : colors.edge,
            width: 1.0,
          ),
          boxShadow: recording
              ? [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: 0.30),
                    blurRadius: 24.0,
                    spreadRadius: 4.0,
                  ),
                ]
              : const [],
        ),
        child: Icon(
          LucideIcons.mic,
          size: 34.0,
          color: recording ? colors.onAccent : colors.accent,
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final int ayah;
  final VoidCallback onRetry;

  const _ResultView({required this.ayah, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final words = hifzDemoWords(ayah);

    final incorrectCount = words
        .where((w) => w.status == HifzWordStatus.incorrect)
        .length;
    final skippedCount = words
        .where((w) => w.status == HifzWordStatus.skipped)
        .length;

    return ListView(
      children: [
        QfSurfaceCard(
          radius: 18.0,
          padding: QurafySpacing.all5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    for (final word in words)
                      TextSpan(
                        text: '${word.text} ',
                        style: _styleFor(context, word.status),
                      ),
                  ],
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: typo.arabic.copyWith(fontSize: 34.0),
              ),
              const SizedBox(height: QurafySpacing.space5),
              Divider(color: colors.edgeSoft, height: 1.0),
              const SizedBox(height: QurafySpacing.space3),
              Row(
                children: [
                  _LegendDot(
                    color: colors.ink,
                    label: context.l10n.hifzCorrect,
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  _LegendDot(
                    color: context.recitationFeedback.incorrect,
                    label: context.l10n.hifzWrong,
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  _LegendDot(
                    color: colors.muted,
                    label: context.l10n.hifzSkipped,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space4),
        QfSurfaceCard(
          radius: 18.0,
          padding: QurafySpacing.all4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.hifzResultTitle,
                      style: typo.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.0,
                      ),
                    ),
                  ),
                  QfChip(
                    label: context.l10n.hifzFlowingPercent(82),
                    variant: QfChipVariant.completed,
                    shape: QfChipShape.pill,
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                context.l10n.hifzResultCounts(incorrectCount, skippedCount),
                style: typo.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Row(
                children: [
                  Expanded(
                    child: QfButton(
                      label: context.l10n.hifzRepeat,
                      icon: LucideIcons.rotateCcw,
                      variant: QfButtonVariant.primary,
                      size: QfButtonSize.md,
                      onPressed: onRetry,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Expanded(
                    child: QfButton(
                      label: context.l10n.commonContinue,
                      icon: LucideIcons.check,
                      variant: QfButtonVariant.secondary,
                      size: QfButtonSize.md,
                      onPressed: () => context.pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  TextStyle _styleFor(BuildContext context, HifzWordStatus status) {
    final colors = context.colors;
    switch (status) {
      case HifzWordStatus.incorrect:
        return TextStyle(
          color: context.recitationFeedback.incorrect,
          decoration: TextDecoration.underline,
          decorationThickness: 1.5,
        );
      case HifzWordStatus.skipped:
        return TextStyle(
          color: colors.muted,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dashed,
          decorationThickness: 1.2,
        );
      case HifzWordStatus.correct:
        return TextStyle(color: colors.ink);
    }
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Container(
          width: 16.0,
          height: 3.0,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2.0),
          ),
        ),
        const SizedBox(width: 4.0),
        Text(
          label,
          style: context.typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }
}
