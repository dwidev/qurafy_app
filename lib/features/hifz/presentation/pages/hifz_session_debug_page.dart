import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../hifz_session_controller.dart';
import '../widgets/hidden_word_placeholder.dart';
import '../widgets/level_dots.dart';
import '../widgets/record_button.dart';
import '../widgets/result_summary_card.dart';
import '../widgets/session_verse_view.dart';
import '../widgets/step_indicator.dart';
import '../widgets/word_chip.dart';

/// Galeri debug sesi hafalan — menampilkan tiap level sembunyi, tiap status
/// kata, dan tiap state mikrofon berdampingan. Hanya dibuka di mode debug.
class HifzSessionDebugPage extends StatelessWidget {
  const HifzSessionDebugPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
          'Galeri sesi hafalan',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 18.0,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: const [
            _Section(title: 'Indikator langkah', child: _StepIndicatorDemo()),
            _Section(title: 'Status kata', child: _WordStatusDemo()),
            _Section(title: 'Level sembunyi (L1–L4)', child: _LevelDemo()),
            _Section(title: 'State mikrofon', child: _MicStateDemo()),
            _Section(title: 'Ringkasan hasil', child: _ResultDemo()),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QfSectionLabel(title),
        const SizedBox(height: QurafySpacing.space2),
        QfSurfaceCard(padding: QurafySpacing.all4, child: child),
        const SizedBox(height: QurafySpacing.space6),
      ],
    );
  }
}

class _StepIndicatorDemo extends StatelessWidget {
  const _StepIndicatorDemo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        StepIndicator(currentIndex: 0),
        SizedBox(height: QurafySpacing.space4),
        StepIndicator(currentIndex: 2),
      ],
    );
  }
}

class _WordStatusDemo extends StatelessWidget {
  const _WordStatusDemo();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final word = 'اللَّهِ';

    final items = <(String, Widget)>[
      (
        'terlihat',
        WordChip(text: word, state: SessionWordState.visible, fontSize: 30.0),
      ),
      (
        'disorot',
        WordChip(
          text: word,
          state: SessionWordState.highlighted,
          fontSize: 30.0,
        ),
      ),
      (
        'benar',
        WordChip(text: word, state: SessionWordState.correct, fontSize: 30.0),
      ),
      (
        'dibantu',
        WordChip(text: word, state: SessionWordState.helped, fontSize: 30.0),
      ),
      (
        'salah',
        WordChip(text: word, state: SessionWordState.incorrect, fontSize: 30.0),
      ),
      (
        'terlewat',
        WordChip(text: word, state: SessionWordState.skipped, fontSize: 30.0),
      ),
      (
        'tersembunyi',
        HiddenWordPlaceholder(text: word, revealStep: 0, fontSize: 30.0),
      ),
      (
        'huruf pertama',
        HiddenWordPlaceholder(text: word, revealStep: 1, fontSize: 30.0),
      ),
    ];

    return Wrap(
      spacing: QurafySpacing.space4,
      runSpacing: QurafySpacing.space4,
      children: [
        for (final item in items)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              item.$2,
              const SizedBox(height: QurafySpacing.space1),
              Text(
                item.$1,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _LevelDemo extends StatelessWidget {
  const _LevelDemo();

  @override
  Widget build(BuildContext context) {
    final words = const ['بِسْمِ', 'اللَّهِ', 'الرَّحْمَٰنِ', 'الرَّحِيمِ'];

    final statesByLevel = <HideLevel, List<SessionWordState>>{
      HideLevel.l1: const [
        SessionWordState.hidden,
        SessionWordState.visible,
        SessionWordState.visible,
        SessionWordState.visible,
      ],
      HideLevel.l2: const [
        SessionWordState.hidden,
        SessionWordState.visible,
        SessionWordState.hidden,
        SessionWordState.visible,
      ],
      HideLevel.l3: const [
        SessionWordState.firstLetter,
        SessionWordState.firstLetter,
        SessionWordState.firstLetter,
        SessionWordState.firstLetter,
      ],
      HideLevel.l4: const [
        SessionWordState.hidden,
        SessionWordState.hidden,
        SessionWordState.hidden,
        SessionWordState.hidden,
      ],
    };

    return Column(
      children: [
        for (final level in HideLevel.values)
          Padding(
            padding: const EdgeInsets.only(bottom: QurafySpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LevelDots(level: level),
                    const SizedBox(width: QurafySpacing.space2),
                    Text(
                      level.label,
                      style: context.typography.caption.copyWith(
                        color: context.colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space2),
                SessionVerseView(
                  words: words,
                  states: statesByLevel[level]!,
                  fontSize: 26.0,
                  ayahMarker: arabicNumeral(1),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MicStateDemo extends StatelessWidget {
  const _MicStateDemo();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Wrap(
      spacing: QurafySpacing.space4,
      runSpacing: QurafySpacing.space4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _mic(context, 'siap', MicState.idle),
        _mic(context, 'merekam', MicState.recording),
        _mic(context, 'memproses', MicState.processing),
        _mic(context, 'hasil', MicState.result),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.micOff, size: 28.0, color: colors.faint),
            const SizedBox(height: QurafySpacing.space1),
            Text(
              'izin ditolak',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.alertCircle, size: 28.0, color: colors.faint),
            const SizedBox(height: QurafySpacing.space1),
            Text(
              'error',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _mic(BuildContext context, String label, MicState state) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RecordButton(state: state, onTap: () {}, size: 72.0),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          label,
          style: context.typography.caption.copyWith(
            color: context.colors.faint,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _ResultDemo extends StatelessWidget {
  const _ResultDemo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ResultSummaryCard(
          correctCount: 6,
          helpedCount: 1,
          wrongCount: 2,
          practiceMode: false,
          onRetry: () {},
          onContinue: () {},
        ),
        const SizedBox(height: QurafySpacing.space3),
        ResultSummaryCard(
          correctCount: 0,
          helpedCount: 0,
          wrongCount: 0,
          practiceMode: true,
          onRetry: () {},
          onContinue: () {},
        ),
      ],
    );
  }
}
