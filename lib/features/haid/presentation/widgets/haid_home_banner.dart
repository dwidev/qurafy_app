import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:qurafy_app/core/design_system/haid_palette.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../bloc/haid_cubit.dart';
import '../bloc/haid_state.dart';

/// Satu baris tenang di beranda saat haid sedang berlangsung.
///
/// Menampilkan pemberitahuan bernuansa "Qadarullah" bahwa haid sedang berjalan
/// beserta status jeda pengingat di atas latar gelombang merah/rose beranimasi
/// halus, memakai tanda cincin-jeda ringkas yang terhubung dengan motif dial
/// pada halaman tracker, dan menghilang sepenuhnya saat tidak aktif.
class HaidHomeBanner extends StatelessWidget {
  final HaidCubit? cubit;

  const HaidHomeBanner({super.key, this.cubit});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final resolved = cubit ?? context.read<HaidCubit>();

    return BlocBuilder<HaidCubit, HaidState>(
      bloc: resolved,
      builder: (context, state) {
        if (!state.isActive) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
          child: QfSurfaceCard(
            onTap: () => context.push(AppRouter.haidTrackerPath),
            border: Border.all(color: palette.periodSoftBorder, width: 1.0),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: _AnimatedHaidWaveBackground(palette: palette),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                    vertical: QurafySpacing.space3,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40.0),
                    child: Row(
                      children: [
                        _PausedCycleMark(
                          edgeColor: palette.periodSoftBorder,
                          accentColor: palette.periodAccent,
                          inkColor: colors.ink,
                        ),
                        const SizedBox(width: QurafySpacing.space3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.haidBannerTitle,
                                style: typography.label.copyWith(
                                  color: colors.ink,
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                state.isPlanPaused
                                    ? l10n.haidBannerSubtitlePaused
                                    : l10n.haidBannerSubtitle,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.0,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: QurafySpacing.space3),
                        Text(
                          l10n.haidBannerAction,
                          style: typography.label.copyWith(
                            color: colors.ink,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Latar gelombang merah/rose berlapis yang bergerak halus dan berulang tanpa
/// patahan di belakang konten banner beranda.
///
/// Menghormati preferensi reduce-motion dengan membekukan fase gelombang pada
/// pose statis yang rapi, serta membebaskan controller saat widget dilepas.
class _AnimatedHaidWaveBackground extends StatefulWidget {
  final HaidPalette palette;

  const _AnimatedHaidWaveBackground({required this.palette});

  @override
  State<_AnimatedHaidWaveBackground> createState() =>
      _AnimatedHaidWaveBackgroundState();
}

class _AnimatedHaidWaveBackgroundState
    extends State<_AnimatedHaidWaveBackground>
    with SingleTickerProviderStateMixin {
  static const Duration _cycleDuration = Duration(milliseconds: 5200);
  static const double _staticPosePhase = 0.25;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycleDuration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = _staticPosePhase;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      key: const ValueKey('haid_home_banner_wave'),
      child: CustomPaint(
        painter: _HaidWavePainter(
          phase: _controller,
          palette: widget.palette,
          isDark: isDark,
        ),
        size: Size.infinite,
      ),
    );
  }
}

/// Pelukis dua lapis gelombang rose lembut dan gelembung kecil yang mengalun
/// periodik penuh `2π` sehingga loop terasa mulus dan tetap menjaga kontras
/// teks di atasnya.
class _HaidWavePainter extends CustomPainter {
  final Animation<double> phase;
  final HaidPalette palette;
  final bool isDark;

  _HaidWavePainter({
    required this.phase,
    required this.palette,
    required this.isDark,
  }) : super(repaint: phase);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final theta = phase.value * math.pi * 2.0;

    final washRect = Offset.zero & size;
    final washPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          palette.periodAccent.withValues(alpha: isDark ? 0.10 : 0.06),
          palette.periodAccent.withValues(alpha: 0.0),
        ],
      ).createShader(washRect);
    canvas.drawRect(washRect, washPaint);

    _drawWave(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.56,
      amplitude: 6.5,
      cycles: 1.0,
      phaseShift: theta,
      color: palette.periodAccent.withValues(alpha: isDark ? 0.14 : 0.10),
    );

    _drawWave(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.72,
      amplitude: 5.0,
      cycles: 2.0,
      phaseShift: -theta + 1.1,
      color: palette.periodFill.withValues(alpha: isDark ? 0.18 : 0.13),
    );

    _drawFloatingDots(canvas, size, theta);
  }

  /// Menggambar satu lapis gelombang sinus halus yang ditutup hingga dasar
  /// kartu banner.
  void _drawWave({
    required Canvas canvas,
    required Size size,
    required double baseY,
    required double amplitude,
    required double cycles,
    required double phaseShift,
    required Color color,
  }) {
    final path = Path()..moveTo(0.0, size.height);
    const segments = 40;
    for (var i = 0; i <= segments; i++) {
      final t = i / segments;
      final x = size.width * t;
      final angle = (t * cycles * math.pi * 2.0) + phaseShift;
      final y = baseY + math.sin(angle) * amplitude;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  /// Menambahkan beberapa titik rose halus yang mengayun pelan mengikuti fase
  /// gelombang agar latar terasa ringan dan ramah tanpa mengganggu teks.
  void _drawFloatingDots(Canvas canvas, Size size, double theta) {
    final dotPaint = Paint()
      ..color = palette.periodAccent.withValues(alpha: isDark ? 0.22 : 0.16);
    final bobA = math.sin(theta) * 3.0;
    final bobB = math.cos(theta) * 2.5;
    final bobC = math.sin(theta + 1.8) * 2.0;

    canvas.drawCircle(
      Offset(size.width * 0.76, size.height * 0.28 + bobA),
      3.5,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.44 + bobB),
      2.2,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.18, size.height * 0.30 + bobC),
      2.4,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HaidWavePainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark ||
        oldDelegate.phase != phase;
  }
}

/// Tanda cincin-jeda tenang berukuran 28dp yang menggabungkan motif busur
/// siklus dan dua garis jeda tipis.
class _PausedCycleMark extends StatelessWidget {
  final Color edgeColor;
  final Color accentColor;
  final Color inkColor;

  const _PausedCycleMark({
    required this.edgeColor,
    required this.accentColor,
    required this.inkColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28.0,
      height: 28.0,
      child: CustomPaint(
        painter: _PausedCycleMarkPainter(
          edgeColor: edgeColor,
          accentColor: accentColor,
          inkColor: inkColor,
        ),
      ),
    );
  }
}

class _PausedCycleMarkPainter extends CustomPainter {
  final Color edgeColor;
  final Color accentColor;
  final Color inkColor;

  const _PausedCycleMarkPainter({
    required this.edgeColor,
    required this.accentColor,
    required this.inkColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final radius = (math.min(size.width, size.height) / 2.0) - 2.0;

    final trackPaint = Paint()
      ..color = edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2.0,
      math.pi * 0.65,
      false,
      arcPaint,
    );

    final barPaint = Paint()
      ..color = inkColor
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 2.6, center.dy - 3.6),
      Offset(center.dx - 2.6, center.dy + 3.6),
      barPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 2.6, center.dy - 3.6),
      Offset(center.dx + 2.6, center.dy + 3.6),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PausedCycleMarkPainter oldDelegate) {
    return oldDelegate.edgeColor != edgeColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.inkColor != inkColor;
  }
}
