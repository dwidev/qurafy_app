import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../hifz_demo_data.dart';
import '../hifz_session_controller.dart';
import '../widgets/hifz_murajaah_view.dart';
import '../widgets/session_verse_view.dart';

/// Halaman mushaf tempat surah Al-Mulk dimulai.
const int _kMurajaahPage = 562;

/// Sesi hafalan harian: muraja'ah (uji dari ingatan) lalu hafalan baru.
///
/// Halaman muraja'ah = [HifzMurajaahView] — mushaf penuh layar tanpa app bar
/// dengan teks disembunyikan, sama persis dengan layar muraja'ah bebas.
class HifzSessionPage extends StatefulWidget {
  final String title;
  final int? page;

  const HifzSessionPage({super.key, required this.title, this.page});

  @override
  State<HifzSessionPage> createState() => _HifzSessionPageState();
}

class _HifzSessionPageState extends State<HifzSessionPage> {
  int _step = 0;

  int get _initialPage => widget.page ?? _kMurajaahPage;

  /// Ayat baru yang sedang dihafal hari ini.
  int get _newAyah => hifzDemoToday.startAyah;

  /// True setelah langkah hafalan selesai: rekaman berikutnya adalah muraja'ah
  /// terakhir untuk menutup target hari ini.
  bool _finalMurajaah = false;

  /// Selesai langkah hafalan: kembali ke mushaf dengan teks masih tertutup,
  /// supaya ayat baru diuji sekali lagi lewat rekaman di halaman aslinya.
  void _onHafalanFinished() {
    if (!mounted) return;
    setState(() {
      _step = 0;
      _finalMurajaah = true;
    });
    _toast(
      context.l10n.hifzMurajaahIntroToast,
      icon: LucideIcons.mic,
      accent: true,
    );
  }

  void _toast(String message, {required IconData icon, bool accent = false}) {
    if (!mounted) return;
    QfMiniToast.show(context, message, icon: icon, accent: accent);
  }

  @override
  Widget build(BuildContext context) {
    final isMurajaah = _step == 0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isMurajaah ? null : _buildAppBar(context),
      body: isMurajaah ? _buildMurajaah() : _buildNewAyah(context, _newAyah),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final newAyah = _newAyah;

    return AppBar(
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      leading: IconButton(
        icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
        onPressed: () => setState(() => _step = 0),
        tooltip: context.l10n.hifzSessionBackToMurajaah,
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.hifzSessionTitle,
            style: typo.heading.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.ink,
              fontSize: 18.0,
              letterSpacing: -0.2,
            ),
          ),
          Text(
            context.l10n.hifzVerseWithSurah(newAyah, widget.title),
            style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
          ),
        ],
      ),
    );
  }

  /// Halaman muraja'ah: mushaf penuh layar + bottom bar.
  Widget _buildMurajaah() {
    return HifzMurajaahView(
      page: _initialPage,
      onBack: () => context.pop(),
      onRevealedAction: _finalMurajaah
          ? _markHafalanDone
          : () => setState(() => _step = 1),
      revealedActionIcon: _finalMurajaah
          ? LucideIcons.listChecks
          : LucideIcons.arrowRight,
      revealedActionTooltip: _finalMurajaah
          ? context.l10n.hifzMarkTodayDone
          : context.l10n.hifzContinueToNew,
    );
  }

  /// Checklist di muraja'ah terakhir menandakan target hari ini beres.
  void _markHafalanDone() {
    _toast(
      context.l10n.hifzTodayDoneToast,
      icon: LucideIcons.circleCheck,
      accent: true,
    );
    if (context.canPop()) context.pop();
  }

  /// Hafalan baru diserahkan ke alur empat langkahnya sendiri.
  Widget _buildNewAyah(BuildContext context, int ayah) {
    return HifzNewAyahFlow(
      surahId: hifzDemoSurahNumber,
      ayah: ayah,
      onFinished: _onHafalanFinished,
    );
  }
}

/// Alur hafalan baru: Dengar → Ikuti → Sembunyi → Rekam.
///
/// Satu ayat per sesi. Indikator di atas bisa diketuk untuk kembali ke langkah
/// mana pun tanpa kehilangan ayat; langkah terakhir mengembalikan hasil bacaan.
class HifzNewAyahFlow extends StatefulWidget {
  final int surahId;
  final int ayah;
  final VoidCallback onFinished;

  const HifzNewAyahFlow({
    super.key,
    required this.surahId,
    required this.ayah,
    required this.onFinished,
  });

  @override
  State<HifzNewAyahFlow> createState() => _HifzNewAyahFlowState();
}

class _HifzNewAyahFlowState extends State<HifzNewAyahFlow> {
  late final HifzSessionController _hafalan;

  /// Tutup ayat saat mengikuti bacaan; komposisi tetap, hanya kata dikaburkan.
  bool _hideAyah = false;

  @override
  void initState() {
    super.initState();
    _hafalan = HifzSessionController(
      surahId: widget.surahId,
      ayahStart: widget.ayah,
      ayahEnd: widget.ayah,
      onFinished: widget.onFinished,
    );
  }

  @override
  void dispose() {
    _hafalan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _hafalan,
      builder: (context, _) {
        final step = _hafalan.step;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space6,
                QurafySpacing.space3,
                QurafySpacing.space6,
                0.0,
              ),
              child: _StepHeader(index: step.index),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space6,
                    vertical: QurafySpacing.space4,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        0.0,
                        constraints.maxHeight - QurafySpacing.space8,
                      ),
                    ),
                    child: Center(child: _buildStepBody(context, step)),
                  ),
                ),
              ),
            ),
            _buildStepDock(context, step),
          ],
        );
      },
    );
  }

  Widget _buildStepBody(BuildContext context, HifzStep step) {
    final h = _hafalan;
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.hifzVerseSingle(widget.ayah),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ),
            if (step == HifzStep.ikuti)
              _HideToggle(
                hidden: _hideAyah,
                onTap: () => setState(() => _hideAyah = !_hideAyah),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space4),
        SessionVerseView(
          words: h.words,
          states: step == HifzStep.ikuti && _hideAyah
              ? List<SessionWordState>.filled(
                  h.words.length,
                  SessionWordState.hidden,
                )
              : h.displayWordStates,
          fontSize: h.arabicFontSize,
          onWordTap: step == HifzStep.sembunyikan ? h.toggleWord : null,
          ayahMarker: arabicNumeral(widget.ayah),
        ),
        const SizedBox(height: QurafySpacing.space6),
        Container(height: 1.0, color: colors.edgeSoft),
        const SizedBox(height: QurafySpacing.space4),
        Text(
          hifzDemoTranslation(widget.ayah),
          textAlign: TextAlign.center,
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 13.5,
            height: 1.6,
          ),
        ),
        const SizedBox(height: QurafySpacing.space6),
        if (step == HifzStep.dengar)
          _Hint(text: context.l10n.hifzListenOnceHint)
        else if (step == HifzStep.ikuti)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RepeatProgress(target: h.repeatTarget, count: h.repeatCount),
              const SizedBox(height: QurafySpacing.space4),
              _TargetChoice(
                target: h.repeatTarget,
                onTarget: h.setRepeatTarget,
              ),
            ],
          )
        else
          _Hint(text: context.l10n.hifzReciteHint),
      ],
    );
  }

  Widget _buildStepDock(BuildContext context, HifzStep step) {
    final h = _hafalan;
    final colors = context.colors;
    final typography = context.typography;
    final increment = step == HifzStep.ikuti && !h.repeatDone;

    final label = switch (step) {
      HifzStep.dengar => context.l10n.hifzContinueToFollow,
      HifzStep.ikuti =>
        h.repeatDone
            ? context.l10n.hifzContinueToTest
            : context.l10n.hifzAddRecitation,
      _ => context.l10n.hifzMurajaahInMushaf,
    };

    final icon = switch (step) {
      HifzStep.dengar => LucideIcons.arrowRight,
      HifzStep.ikuti => increment ? LucideIcons.plus : LucideIcons.arrowRight,
      _ => LucideIcons.bookOpen,
    };

    final onPressed = switch (step) {
      HifzStep.dengar => h.nextStep,
      HifzStep.ikuti => increment ? h.incrementRepeat : h.nextStep,
      _ => widget.onFinished,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space3,
        QurafySpacing.space6,
        QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(top: BorderSide(color: colors.edgeSoft, width: 0.8)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (step == HifzStep.dengar)
            Padding(
              padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
              child: Row(
                children: [
                  _PlayCircle(playing: h.playing, onTap: h.togglePlay),
                  const SizedBox(width: QurafySpacing.space4),
                  _SpeedText(speed: h.speed, onSpeed: h.setSpeed),
                ],
              ),
            ),
          if (step == HifzStep.ikuti)
            Padding(
              padding: const EdgeInsets.only(bottom: QurafySpacing.space2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.hifzRepeatProgress(
                        h.repeatCount,
                        h.repeatTarget,
                      ),
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          QfButton(
            label: label,
            icon: icon,
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            expand: true,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

/// Tombol mata untuk menutup ayat saat mengikuti bacaan.
class _HideToggle extends StatelessWidget {
  final bool hidden;
  final VoidCallback onTap;

  const _HideToggle({required this.hidden, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IconButton(
      onPressed: onTap,
      icon: Icon(
        hidden ? LucideIcons.eyeOff : LucideIcons.eye,
        size: 18.0,
        color: hidden ? colors.ink : colors.muted,
      ),
      tooltip: hidden ? context.l10n.hifzShowVerse : context.l10n.hifzHideVerse,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36.0, minHeight: 36.0),
    );
  }
}

/// Header langkah: nomor, nama langkah, dan garis progres tipis.
///
/// Bukan tab bar — hanya satu langkah yang tampil, jadi mata tidak memindai
/// empat label sekaligus.
class _StepHeader extends StatelessWidget {
  final int index;

  const _StepHeader({required this.index});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final names = [
      context.l10n.hifzStepListen,
      context.l10n.hifzStepFollow,
      context.l10n.hifzStepTest,
    ];
    final safeIndex = index.clamp(0, names.length - 1);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.hifzStepOf(safeIndex + 1, names.length),
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.0,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          names[safeIndex],
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 22.0,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        ClipRRect(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (safeIndex + 1) / names.length),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 2.0,
              backgroundColor: colors.edgeSoft,
              valueColor: AlwaysStoppedAnimation<Color>(colors.ink),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pilihan jumlah ulangan bacaan di langkah Ikuti.
class _TargetChoice extends StatelessWidget {
  final int target;
  final ValueChanged<int> onTarget;

  static const List<int> _targets = [3, 5, 7];

  const _TargetChoice({required this.target, required this.onTarget});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            context.l10n.hifzRepeatCount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
        ),
        for (final value in _targets)
          GestureDetector(
            onTap: () => onTarget(value),
            behavior: HitTestBehavior.opaque,
            child: Semantics(
              button: true,
              selected: value == target,
              label: context.l10n.hifzRepeatTimes(value),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space2,
                  vertical: QurafySpacing.space2,
                ),
                child: Text(
                  '$value×',
                  style: typography.caption.copyWith(
                    color: value == target ? colors.ink : colors.faint,
                    fontWeight: value == target
                        ? FontWeight.w600
                        : FontWeight.w400,
                    fontSize: 12.0,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Satu baris petunjuk tanpa kotak atau ikon — cukup teks tenang.
class _Hint extends StatelessWidget {
  final String text;

  const _Hint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.typography.caption.copyWith(
        color: context.colors.muted,
        fontSize: 12.5,
        height: 1.5,
      ),
    );
  }
}

/// Meter bacaan ulang: lima garis pendek, bukan titik atau chip.
class _RepeatProgress extends StatelessWidget {
  final int target;
  final int count;

  const _RepeatProgress({required this.target, required this.count});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        for (var i = 0; i < target; i++) ...[
          if (i > 0) const SizedBox(width: 5.0),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 26.0,
            height: 3.0,
            decoration: BoxDecoration(
              color: i < count ? colors.ink : colors.edgeSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tombol putar audio: lingkaran tinta saat aktif, garis tipis saat diam.
class _PlayCircle extends StatelessWidget {
  final bool playing;
  final VoidCallback onTap;

  const _PlayCircle({required this.playing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: playing
          ? context.l10n.hifzPauseSample
          : context.l10n.hifzPlaySample,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46.0,
          height: 46.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: playing ? colors.ink : colors.surface,
            border: Border.all(
              color: playing ? colors.ink : colors.edgeSoft,
              width: 1.0,
            ),
          ),
          child: Icon(
            playing ? LucideIcons.pause : LucideIcons.play,
            size: 18.0,
            color: playing ? colors.paper : colors.ink,
          ),
        ),
      ),
    );
  }
}

/// Kecepatan audio sebagai teks biasa — tanpa pill, tanpa isian.
class _SpeedText extends StatelessWidget {
  final double speed;
  final ValueChanged<double> onSpeed;

  static const List<double> _speeds = [0.75, 1.0, 1.25];

  const _SpeedText({required this.speed, required this.onSpeed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final value in _speeds)
          GestureDetector(
            onTap: () => onSpeed(value),
            behavior: HitTestBehavior.opaque,
            child: Semantics(
              button: true,
              selected: value == speed,
              label: context.l10n.hifzSpeed(_label(value)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space2,
                  vertical: QurafySpacing.space2,
                ),
                child: Text(
                  _label(value),
                  style: typography.caption.copyWith(
                    color: value == speed ? colors.ink : colors.faint,
                    fontWeight: value == speed
                        ? FontWeight.w600
                        : FontWeight.w400,
                    fontSize: 12.0,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _label(double value) =>
      value == 1.0 ? '1×' : '${value.toStringAsFixed(2).replaceAll('.', ',')}×';
}
