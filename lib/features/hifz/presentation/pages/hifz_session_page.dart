import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_madinah_page.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_page_skeleton.dart';
import '../../../quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import '../../../quran/presentation/bloc/mushaf/mushaf_page_state.dart';
import '../hifz_demo_data.dart';
import '../hifz_session_controller.dart';
import '../recording/hifz_recitation_recorder.dart';
import '../widgets/session_verse_view.dart';

/// Halaman mushaf tempat surah Al-Mulk dimulai.
const int _kMurajaahPage = 562;

/// Sesi hafalan harian: muraja'ah (uji dari ingatan) lalu hafalan baru.
///
/// Halaman muraja'ah = **halaman mushaf reader asli** ([MushafMadinahPage])
/// penuh layar tanpa app bar. Teks Arab disembunyikan (mode `hideText`) dan
/// diganti titik-titik; nomor ayat tetap tampil. Saat merekam dengan mikrofon
/// asli, kata tersingkap **live** mengikuti tempo bacaan (~1,6 kata/detik) dan
/// berhenti saat diam.
///
/// shortcut: reveal memakai tempo tetap + gerbang bicara, bukan ASR/alignment
/// per kata. Untuk sinkron persis, sambungkan ke backend recitation.
class HifzSessionPage extends StatefulWidget {
  final String title;

  const HifzSessionPage({super.key, required this.title});

  @override
  State<HifzSessionPage> createState() => _HifzSessionPageState();
}

class _HifzSessionPageState extends State<HifzSessionPage> {
  int _step = 0;

  /// Status rekaman muraja'ah + teks yang sudah tersingkap.
  bool _recording = false;
  bool _murajaahRevealed = false;

  /// Mikrofon tidak tersedia (izin ditolak / tanpa input audio). Saat ini
  /// tombol lanjut tetap ditampilkan agar user tak terhalang.
  bool _audioUnavailable = false;

  /// Perekam mikrofon asli.
  final HifzRecitationRecorder _recorder = HifzRecitationRecorder();

  /// Ayat baru yang sedang dihafal hari ini.
  int get _newAyah => hifzDemoToday.startAyah;

  /// Level mikrofon terkini (0..1) untuk waveform; 0 saat diam.
  double _micLevel = 0.0;

  /// Ambang bicara (dBFS) untuk waveform & gerbang.
  static const double _speechThreshold = -34.0;

  /// Bottom bar bisa disembunyikan ke bawah agar tidak menutupi ayat terakhir.
  bool _barVisible = true;

  /// True setelah langkah hafalan selesai: rekaman berikutnya adalah muraja'ah
  /// terakhir untuk menutup target hari ini.
  bool _finalMurajaah = false;

  static const String _introToast =
      'Lafalkan dari hafalan, lalu ketuk mikrofon untuk memeriksa.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _toast(_introToast, icon: LucideIcons.info);
    });
  }

  @override
  void dispose() {
    unawaited(_recorder.dispose());
    super.dispose();
  }

  /// Selesai langkah hafalan: kembali ke mushaf dengan teks masih tertutup,
  /// supaya ayat baru diuji sekali lagi lewat rekaman di halaman aslinya.
  void _onHafalanFinished() {
    if (!mounted) return;
    setState(() {
      _step = 0;
      _murajaahRevealed = false;
      _barVisible = true;
      _finalMurajaah = true;
    });
    _toast(
      'Muraja\'ah terakhir: rekam dari hafalan.',
      icon: LucideIcons.mic,
      accent: true,
    );
  }

  void _toast(String message, {required IconData icon, bool accent = false}) {
    if (!mounted) return;
    QfMiniToast.show(context, message, icon: icon, accent: accent);
  }

  Future<void> _onMicPressed() async {
    if (_recording) {
      await _stopRecording();
      return;
    }

    if (_murajaahRevealed) {
      setState(() => _murajaahRevealed = false);
      _toast(_introToast, icon: LucideIcons.info);
      return;
    }

    await _startRecording();
  }

  Future<void> _startRecording() async {
    _toast('Menyiapkan mikrofon…', icon: LucideIcons.mic);

    var ok = false;
    try {
      ok = await _recorder.start(onLevel: _onLevel);
    } catch (_) {
      // Perangkat/emulator tanpa input audio bisa melempar error.
      ok = false;
    }
    if (!mounted) return;

    if (!ok) {
      setState(() => _audioUnavailable = true);
      _toast(
        'Tidak ada input audio. Kamu tetap bisa lanjut ke hafalan baru.',
        icon: LucideIcons.alertCircle,
      );
      return;
    }

    setState(() {
      _recording = true;
      _audioUnavailable = false;
      _micLevel = 0.0;
    });
    _toast('Merekam… lafalkan ayat.', icon: LucideIcons.mic, accent: true);
  }

  /// Level mikrofon hanya untuk waveform. Teks tidak digerakkan amplitudo —
  /// sinkron per kata butuh ASR backend.
  void _onLevel(double db) {
    if (!mounted || !_recording) return;
    final speaking = db > _speechThreshold;
    final level = speaking
        ? ((db - _speechThreshold) / 20.0).clamp(0.0, 1.0)
        : 0.0;
    setState(() => _micLevel = level);
  }

  Future<void> _stopRecording() async {
    await _recorder.stop();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _murajaahRevealed = true;
      _micLevel = 0.0;
    });
    _toast(
      _finalMurajaah
          ? 'Target hafalan hari ini selesai.'
          : 'Selesai. Teks ditampilkan.',
      icon: LucideIcons.check,
      accent: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isMurajaah = _step == 0;

    return BlocProvider<MushafPageCubit>(
      create: (_) => getIt<MushafPageCubit>()..loadPage(_kMurajaahPage),
      child: Scaffold(
        backgroundColor: colors.paper,
        appBar: isMurajaah ? null : _buildAppBar(context),
        body: SafeArea(
          child: isMurajaah
              ? _buildMurajaah(context)
              : _buildNewAyah(context, _newAyah),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final newAyah = _newAyah;

    return AppBar(
      backgroundColor: colors.paper,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      leading: IconButton(
        icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
        onPressed: () => setState(() => _step = 0),
        tooltip: 'Kembali ke muraja\'ah',
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hafalan baru',
            style: typo.heading.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.ink,
              fontSize: 18.0,
              letterSpacing: -0.2,
            ),
          ),
          Text(
            'Ayat $newAyah · ${widget.title}',
            style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
          ),
        ],
      ),
    );
  }

  /// Halaman muraja'ah: mushaf penuh layar + bottom bar.
  Widget _buildMurajaah(BuildContext context) {
    return BlocBuilder<MushafPageCubit, MushafPageState>(
      builder: (context, state) {
        return Stack(
          children: [
            Positioned.fill(child: _buildMushafBody(context, state)),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              left: 0.0,
              right: 0.0,
              bottom: _barVisible ? 40.0 : -96.0,
              child: Center(child: _buildBottomBar(context)),
            ),
            Positioned(
              left: 0.0,
              right: 0.0,
              bottom: 8.0,
              child: Center(
                child: _BarHandle(expanded: _barVisible, onTap: _toggleBar),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMushafBody(BuildContext context, MushafPageState state) {
    if (state is MushafPageLoaded) {
      return MushafMadinahPage(
        pageData: state.page,
        hideText: !_murajaahRevealed,
      );
    }

    if (state is MushafPageError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Halaman mushaf belum dapat dimuat.',
                textAlign: TextAlign.center,
                style: context.typography.body.copyWith(
                  color: context.colors.muted,
                  fontSize: 13.0,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              QfButton(
                label: 'Coba lagi',
                variant: QfButtonVariant.secondary,
                size: QfButtonSize.md,
                onPressed: () =>
                    context.read<MushafPageCubit>().loadPage(_kMurajaahPage),
              ),
            ],
          ),
        ),
      );
    }

    return const MushafPageSkeleton();
  }

  void _toggleBar() => setState(() => _barVisible = !_barVisible);

  /// Checklist di muraja'ah terakhir menandakan target hari ini beres.
  void _markHafalanDone() {
    _toast(
      'Hafalan hari ini selesai.',
      icon: LucideIcons.circleCheck,
      accent: true,
    );
    if (context.canPop()) context.pop();
  }

  void _onBarDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 120) setState(() => _barVisible = false);
    if (velocity < -120) setState(() => _barVisible = true);
  }

  Widget _buildBottomBar(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onVerticalDragEnd: _onBarDrag,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        decoration: BoxDecoration(
          gradient: kQfDarkGradient,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(color: colors.planSurfaceBorder, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18.0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BarButton(
              icon: LucideIcons.arrowLeft,
              tooltip: 'Kembali',
              onTap: () => context.pop(),
            ),
            const SizedBox(width: 6.0),
            _MicAction(recording: _recording, onTap: _onMicPressed),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
              child: _recording
                  ? Padding(
                      padding: const EdgeInsets.only(left: 10.0),
                      child: _RecordingWave(level: _micLevel),
                    )
                  : const SizedBox(width: 0.0, height: 0.0),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
              child: (_murajaahRevealed || _audioUnavailable)
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: _BarButton(
                        icon: _finalMurajaah
                            ? LucideIcons.listChecks
                            : LucideIcons.arrowRight,
                        tooltip: _finalMurajaah
                            ? 'Tandai hafalan hari ini selesai'
                            : 'Lanjut ke hafalan baru',
                        emphasized: true,
                        onTap: _finalMurajaah
                            ? _markHafalanDone
                            : () => setState(() => _step = 1),
                      ),
                    )
                  : const SizedBox(width: 0.0, height: 0.0),
            ),
          ],
        ),
      ),
    );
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
                'Ayat ${widget.ayah}',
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
          _Hint(text: 'Dengarkan sekali tanpa membaca, lalu ikuti pelan-pelan.')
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
          _Hint(text: 'Baca dari hafalan. Ketuk kata untuk melihatnya.'),
      ],
    );
  }

  Widget _buildStepDock(BuildContext context, HifzStep step) {
    final h = _hafalan;
    final colors = context.colors;
    final typography = context.typography;
    final increment = step == HifzStep.ikuti && !h.repeatDone;

    final label = switch (step) {
      HifzStep.dengar => 'Lanjut ke ikuti',
      HifzStep.ikuti => h.repeatDone ? 'Lanjut ke uji' : 'Tambah bacaan',
      _ => 'Muraja\'ah di mushaf',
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
                      '${h.repeatCount} dari ${h.repeatTarget} bacaan',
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

/// Tombol mikrofon bulat di bottom bar — merekam lalu menyingkap teks.
class _MicAction extends StatelessWidget {
  final bool recording;
  final VoidCallback onTap;

  const _MicAction({required this.recording, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: 44.0,
        height: 44.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: recording ? colors.accentDeep : colors.accent,
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: recording ? 0.45 : 0.22),
              blurRadius: recording ? 10.0 : 5.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          recording ? LucideIcons.square : LucideIcons.mic,
          size: 19.0,
          color: colors.onAccent,
        ),
      ),
    );
  }
}

/// Tombol ikon bulat netral di bottom bar (kembali / lanjut).
class _BarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool emphasized;

  const _BarButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 40.0,
          height: 40.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: emphasized
                ? Colors.white
                : Colors.white.withValues(alpha: 0.10),
          ),
          child: Icon(
            icon,
            size: 19.0,
            color: emphasized ? const Color(0xFF0A0A0A) : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Pegangan kecil untuk menampilkan/menyembunyikan bottom bar.
class _BarHandle extends StatelessWidget {
  final bool expanded;
  final VoidCallback onTap;

  const _BarHandle({required this.expanded, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 44.0,
        height: 22.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          expanded ? LucideIcons.chevronDown : LucideIcons.chevronUp,
          size: 15.0,
          color: colors.muted,
        ),
      ),
    );
  }
}

/// Gelombang audio reaktif saat merekam — rata saat diam, bergelombang saat
/// bersuara (mengikuti level mikrofon, bukan animasi waktu).
class _RecordingWave extends StatefulWidget {
  final double level;

  const _RecordingWave({required this.level});

  @override
  State<_RecordingWave> createState() => _RecordingWaveState();
}

class _RecordingWaveState extends State<_RecordingWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final level = widget.level.clamp(0.0, 1.0);
    const barCount = 14;

    return SizedBox(
      height: 26.0,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < barCount; i++)
                Container(
                  width: 3.0,
                  height:
                      4.0 +
                      18.0 *
                          level *
                          (0.5 +
                              0.5 * math.sin(2 * math.pi * (t * 2 + i * 0.22))),
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [colors.accentDeep, colors.accent],
                    ),
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
            ],
          );
        },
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
      tooltip: hidden ? 'Tampilkan ayat' : 'Sembunyikan ayat',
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
  static const List<String> _names = ['Dengar', 'Ikuti', 'Uji'];

  final int index;

  const _StepHeader({required this.index});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final safeIndex = index.clamp(0, _names.length - 1);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Langkah ${safeIndex + 1} dari ${_names.length}',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.0,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          _names[safeIndex],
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
            tween: Tween(end: (safeIndex + 1) / _names.length),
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
            'Jumlah ulangan',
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
              label: 'Ulangi $value kali',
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
      label: playing ? 'Jeda audio contoh' : 'Putar audio contoh',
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
              label: 'Kecepatan ${_label(value)}',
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
