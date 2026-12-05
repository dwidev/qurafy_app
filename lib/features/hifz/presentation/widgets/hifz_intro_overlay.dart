import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_circle_button.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../../../core/widgets/reader/qf_flowing_word.dart';
import '../hifz_demo_data.dart';
import 'reveal_arabic_word.dart';

/// Pengantar mode hafalan sebagai **overlay blur** di atas layar rencana.
///
/// Mengikuti pola overlay Qurafy lain (perayaan sesi, kartu bagikan):
/// `showGeneralDialog` + `BackdropFilter` + tema gelap, isi duduk langsung di
/// atas latar yang diburamkan — tanpa kartu putih.
///
/// Dua langkah berputar terus tanpa berhenti:
/// 1. **Dengar** — teks tersapu *flowing* kata demi kata + bilah audio.
/// 2. **Uji** — teks menghilang lalu tersingkap perlahan ([RevealArabicWord])
///    + mikrofon berdenyut.
///
/// Overlay tidak menutup sendiri dan tidak menutup lewat ketukan latar: selama
/// mode hafalan masih dalam pengembangan, pengguna tidak boleh masuk ke alur
/// di belakangnya. Satu-satunya jalan keluar adalah tombol kembali di kiri atas
/// — tanpa itu pengguna terjebak di layar ini. Catatan pengembangan ditampilkan
/// sebagai chip hijau supaya jelas terbaca, bukan teks kecil yang terlewat.
class HifzIntroOverlay extends StatefulWidget {
  const HifzIntroOverlay({super.key, this.onBack});

  /// Aksi tombol kembali. Bawaannya menutup overlay lalu kembali ke dashboard,
  /// bukan ke layar hafalan di belakangnya — fitur ini belum siap dipakai, jadi
  /// pengguna tidak ditinggal di layar kosongnya.
  final VoidCallback? onBack;

  /// Menampilkan overlay dan menunggu sampai ia ditutup.
  static Future<void> show(BuildContext context) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.l10n.hifzIntroBarrier,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      transitionDuration: const Duration(milliseconds: 360),
      pageBuilder: (_, _, _) => const HifzIntroOverlay(),
      transitionBuilder: (_, animation, _, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 12.0 * curve.value,
            sigmaY: 12.0 * curve.value,
          ),
          child: FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1.0).animate(curve),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  State<HifzIntroOverlay> createState() => _HifzIntroOverlayState();
}

class _HifzIntroOverlayState extends State<HifzIntroOverlay>
    with SingleTickerProviderStateMixin {
  static const double _dengarEnd = 0.42;
  static const double _ujiStart = 0.50;
  static const double _ujiEnd = 0.95;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 10000),
  );

  static final List<String> _words = hifzDemoVerse(1)
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList(growable: false);

  /// Apakah animasi sudah dijalankan. `didChangeDependencies` bisa terpanggil
  /// berkali-kali, sedangkan `repeat` tidak boleh dipanggil ulang.
  bool _configured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = _ujiEnd;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Tutup overlay dulu, baru pindah ke dashboard. Router diambil sebelum pop
  /// supaya context overlay yang sudah dilepas tidak dipakai lagi.
  void _backToDashboard(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(AppRouter.dashboardPath);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Theme(
        data: QurafyTheme.dark,
        child: Builder(
          builder: (context) {
            final colors = context.colors;
            final typography = context.typography;

            return SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: QurafySpacing.space2,
                    left: QurafySpacing.space4,
                    child: QfCircleButton(
                      icon: LucideIcons.arrowLeft,
                      onTap: widget.onBack ?? () => _backToDashboard(context),
                    ),
                  ),
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space6,
                        vertical: QurafySpacing.space6,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360.0),
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            final t = _controller.value;
                            final listening = t < _ujiStart;
                            final progress = listening
                                ? (t / _dengarEnd).clamp(0.0, 1.0)
                                : ((t - _ujiStart) / (_ujiEnd - _ujiStart))
                                      .clamp(0.0, 1.0);

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Qurafy',
                                  textAlign: TextAlign.center,
                                  style: typography.fontVoice.copyWith(
                                    color: colors.ink,
                                    fontSize: 22.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space1),
                                Text(
                                  context.l10n.hifzModeBadge,
                                  textAlign: TextAlign.center,
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space6),
                                _PhaseIndicator(listening: listening),
                                const SizedBox(height: QurafySpacing.space5),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 420),
                                  child: _buildVerse(listening, progress),
                                ),
                                const SizedBox(height: QurafySpacing.space6),
                                SizedBox(
                                  height: 72.0,
                                  child: Center(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      child: listening
                                          ? _AudioWave(
                                              key: const ValueKey('wave'),
                                              t: t,
                                            )
                                          : _MicPulse(
                                              key: const ValueKey('mic'),
                                              progress: progress,
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  child: Text(
                                    listening
                                        ? context.l10n.hifzIntroListening
                                        : context.l10n.hifzIntroReciting,
                                    key: ValueKey(listening),
                                    textAlign: TextAlign.center,
                                    style: typography.caption.copyWith(
                                      color: colors.muted,
                                      fontSize: 12.5,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space6),
                                Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: QfChip(
                                      label: context.l10n.hifzIntroWip,
                                      variant: QfChipVariant.completed,
                                      icon: Icon(
                                        LucideIcons.hourglass,
                                        size: 13.0,
                                        color: colors.accent,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildVerse(bool listening, double progress) {
    final colors = context.colors;
    final typography = context.typography;
    final style = typography.arabic.copyWith(
      fontSize: 26.0,
      height: 1.9,
      color: Colors.white,
    );
    // Bacaan Arab dibuat putih penuh; hanya kata yang belum terbaca yang
    // diredupkan supaya alur flowing tetap terlihat.
    final verseColors = listening
        ? colors.copyWith(
            ink: Colors.white.withValues(alpha: 0.35),
            accent: Colors.white,
          )
        : colors.copyWith(ink: Colors.white, accent: Colors.white);
    final count = _words.length;
    final playhead = progress * count;
    final index = playhead.floor();

    return SizedBox(
      key: ValueKey('verse-$listening'),
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.center,
        runAlignment: WrapAlignment.center,
        textDirection: TextDirection.rtl,
        spacing: 8.0,
        runSpacing: 8.0,
        children: [
          for (var i = 0; i < count; i++)
            listening
                ? QfFlowingWord(
                    text: _words[i],
                    isCurrent: i == index && index < count,
                    isPast: i < index,
                    baseStyle: style,
                    colors: verseColors,
                    trailingSpace: false,
                  )
                : RevealArabicWord(
                    text: _words[i],
                    progress: (playhead - i).clamp(0.0, 1.0),
                    baseStyle: style,
                    colors: verseColors,
                  ),
        ],
      ),
    );
  }
}

/// Penanda dua fase sebagai stepper: titik + label + garis penghubung.
///
/// Lebih tenang daripada dua pil tombol — terasa seperti urutan langkah
/// (Dengar → Uji), bukan filter yang bisa ditekan.
class _PhaseIndicator extends StatelessWidget {
  final bool listening;

  const _PhaseIndicator({required this.listening});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dengarActive = listening;
    final ujiActive = !listening;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StepMarker(active: dengarActive, done: ujiActive),
        const SizedBox(width: 7.0),
        _StepLabel(text: context.l10n.hifzStepListen, active: dengarActive),
        const SizedBox(width: 12.0),
        AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
          width: 34.0,
          height: 1.5,
          color: ujiActive
              ? colors.accent.withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.14),
        ),
        const SizedBox(width: 12.0),
        _StepMarker(active: ujiActive, done: false),
        const SizedBox(width: 7.0),
        _StepLabel(text: context.l10n.hifzStepTest, active: ujiActive),
      ],
    );
  }
}

/// Titik status satu fase: aktif (bercahaya), lewat (redup terisi), atau
/// menunggu (cincin tipis).
class _StepMarker extends StatelessWidget {
  final bool active;
  final bool done;

  const _StepMarker({required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (active) {
      return Container(
        width: 10.0,
        height: 10.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.accent,
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: 0.55),
              blurRadius: 7.0,
              spreadRadius: 1.0,
            ),
          ],
        ),
      );
    }

    return Container(
      width: 8.0,
      height: 8.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? colors.accent.withValues(alpha: 0.5) : Colors.transparent,
        border: done
            ? null
            : Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1.0,
              ),
      ),
    );
  }
}

/// Label fase: aktif putih tebal, menunggu redup.
class _StepLabel extends StatelessWidget {
  final String text;
  final bool active;

  const _StepLabel({required this.text, required this.active});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      text,
      style: typography.caption.copyWith(
        color: active ? Colors.white : colors.muted,
        fontSize: 13.0,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}

/// Bilah audio yang berdenyut — fase "Dengar".
class _AudioWave extends StatelessWidget {
  final double t;

  const _AudioWave({super.key, required this.t});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const barCount = 21;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < barCount; i++) _bar(colors: colors, index: i),
      ],
    );
  }

  Widget _bar({required QurafyColors colors, required int index}) {
    // Denyut lambat (~0.4 Hz) supaya terbaca tenang, bukan gelisah.
    final amplitude =
        0.5 + 0.5 * math.sin(2 * math.pi * (t * 4 + index * 0.32));
    final alpha = 0.35 + 0.55 * amplitude;
    return Container(
      width: 3.0,
      height: 5.0 + 25.0 * amplitude,
      margin: const EdgeInsets.symmetric(horizontal: 2.0),
      decoration: BoxDecoration(
        // Gradasi vertical: pekat di dasar, terang di puncak.
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            colors.accentDeep.withValues(alpha: alpha),
            colors.accent.withValues(alpha: alpha),
          ],
        ),
        borderRadius: BorderRadius.circular(2.0),
      ),
    );
  }
}

/// Mikrofon berdenyut dengan cincin mengembang — fase "Uji".
class _MicPulse extends StatelessWidget {
  final double progress;

  const _MicPulse({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: 68.0,
      height: 68.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final offset in const [0.0, 0.5])
            _ring(colors: colors, phase: (progress * 2 + offset) % 1.0),
          Container(
            width: 46.0,
            height: 46.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.accent, colors.accentDeep],
              ),
            ),
            child: Icon(LucideIcons.mic, size: 20.0, color: colors.onAccent),
          ),
        ],
      ),
    );
  }

  Widget _ring({required QurafyColors colors, required double phase}) {
    final size = 46.0 + 22.0 * phase;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.accent.withValues(alpha: (1.0 - phase) * 0.45),
          width: 1.5,
        ),
      ),
    );
  }
}
