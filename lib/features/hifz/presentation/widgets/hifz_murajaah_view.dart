import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_madinah_page.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_page_skeleton.dart';
import '../../../quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import '../../../quran/presentation/bloc/mushaf/mushaf_page_state.dart';
import '../recording/hifz_recitation_recorder.dart';

/// Tampilan muraja'ah: satu halaman mushaf penuh layar dengan teks disembunyikan
/// dan diganti titik-titik, nomor ayat tetap tampil.
///
/// Dipakai dua tempat: langkah pertama [HifzSessionPage] dan layar muraja'ah
/// bebas. Widget ini sengaja tidak tahu apa pun soal rencana hafalan — ia hanya
/// memuat satu halaman mushaf, merekam bacaan, lalu menyingkap teks. Apa yang
/// terjadi setelah teks tersingkap diserahkan ke pemanggil lewat
/// [onRevealedAction].
///
/// Saat merekam dengan mikrofon asli, kata tersingkap **live** mengikuti tempo
/// bacaan (~1,6 kata/detik) dan berhenti saat diam.
///
/// shortcut: reveal memakai tempo tetap + gerbang bicara, bukan ASR/alignment
/// per kata. Untuk sinkron persis, sambungkan ke backend recitation.
class HifzMurajaahView extends StatefulWidget {
  /// Nomor halaman mushaf (1–604) yang ditampilkan.
  final int page;

  /// Tombol kembali di bottom bar.
  final VoidCallback onBack;

  /// Aksi tambahan yang muncul setelah teks tersingkap. `null` → hanya tombol
  /// kembali, seperti pada muraja'ah bebas.
  final VoidCallback? onRevealedAction;

  /// Ikon & label aksesibel untuk [onRevealedAction].
  final IconData revealedActionIcon;
  final String? revealedActionTooltip;

  const HifzMurajaahView({
    super.key,
    required this.page,
    required this.onBack,
    this.onRevealedAction,
    this.revealedActionIcon = LucideIcons.arrowRight,
    this.revealedActionTooltip,
  });

  @override
  State<HifzMurajaahView> createState() => _HifzMurajaahViewState();
}

class _HifzMurajaahViewState extends State<HifzMurajaahView> {
  bool _recording = false;
  bool _revealed = false;

  /// Mikrofon tidak tersedia (izin ditolak / tanpa input audio). Tombol lanjut
  /// tetap ditampilkan agar user tak terhalang.
  bool _audioUnavailable = false;

  /// Level mikrofon terkini (0..1) untuk waveform; 0 saat diam.
  double _micLevel = 0.0;

  /// Ambang bicara (dBFS) untuk waveform & gerbang.
  static const double _speechThreshold = -34.0;

  /// Bottom bar bisa disembunyikan ke bawah agar tidak menutupi ayat terakhir.
  bool _barVisible = true;

  /// Perekam mikrofon asli.
  final HifzRecitationRecorder _recorder = HifzRecitationRecorder();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _toast(context.l10n.hifzMurajaahIntro, icon: LucideIcons.info);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_recorder.dispose());
    super.dispose();
  }

  void _toast(String message, {required IconData icon, bool accent = false}) {
    if (!mounted) return;
    QfMiniToast.show(
      context,
      message,
      icon: icon,
      accent: accent,
      bottomOffset: 112.0,
    );
  }

  Future<void> _onMicPressed() async {
    if (_recording) {
      await _stopRecording();
      return;
    }

    if (_revealed) {
      setState(() => _revealed = false);
      _toast(context.l10n.hifzMurajaahIntro, icon: LucideIcons.info);
      return;
    }

    await _startRecording();
  }

  Future<void> _startRecording() async {
    _toast(context.l10n.hifzMurajaahPrepareMic, icon: LucideIcons.mic);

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
      _toast(context.l10n.hifzMurajaahNoAudio, icon: LucideIcons.alertCircle);
      return;
    }

    setState(() {
      _recording = true;
      _audioUnavailable = false;
      _micLevel = 0.0;
    });
    _toast(
      context.l10n.hifzMurajaahRecording,
      icon: LucideIcons.mic,
      accent: true,
    );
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
      _revealed = true;
      _micLevel = 0.0;
    });
    _toast(
      context.l10n.hifzMurajaahDone,
      icon: LucideIcons.check,
      accent: true,
    );
  }

  void _toggleBar() => setState(() => _barVisible = !_barVisible);

  void _onBarDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 120) setState(() => _barVisible = false);
    if (velocity < -120) setState(() => _barVisible = true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MushafPageCubit>(
      create: (_) => getIt<MushafPageCubit>()
        ..loadPage(
          widget.page,
          language: context.read<LocaleCubit>().state.code,
        ),
      child: SafeArea(
        child: BlocBuilder<MushafPageCubit, MushafPageState>(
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
        ),
      ),
    );
  }

  Widget _buildMushafBody(BuildContext context, MushafPageState state) {
    if (state is MushafPageLoaded) {
      return MushafMadinahPage(pageData: state.page, hideText: !_revealed);
    }

    if (state is MushafPageError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.hifzMushafLoadFailed,
                textAlign: TextAlign.center,
                style: context.typography.body.copyWith(
                  color: context.colors.muted,
                  fontSize: 13.0,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              QfButton(
                label: context.l10n.commonRetry,
                variant: QfButtonVariant.secondary,
                size: QfButtonSize.md,
                onPressed: () => context.read<MushafPageCubit>().loadPage(
                  widget.page,
                  language: context.read<LocaleCubit>().state.code,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const MushafPageSkeleton();
  }

  Widget _buildBottomBar(BuildContext context) {
    final colors = context.colors;
    final showAction =
        widget.onRevealedAction != null && (_revealed || _audioUnavailable);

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
              tooltip: context.l10n.hifzBack,
              onTap: widget.onBack,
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
              child: showAction
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: _BarButton(
                        icon: widget.revealedActionIcon,
                        tooltip:
                            widget.revealedActionTooltip ??
                            context.l10n.hifzContinue,
                        emphasized: true,
                        onTap: widget.onRevealedAction!,
                      ),
                    )
                  : const SizedBox(width: 0.0, height: 0.0),
            ),
          ],
        ),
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
