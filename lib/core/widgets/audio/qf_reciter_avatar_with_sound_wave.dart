import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Avatar qari beranimasi border ombak cairan lembut saat audio diputar.
///
/// Reusable lintas fitur: pemilih qari memakainya di kartu grid, banner adzan
/// memakainya sebagai penanda audio yang sedang berbunyi. Semua ukuran ikut
/// [size] agar animasi tetap proporsional di avatar kecil maupun besar.
class QfReciterAvatarWithSoundWave extends StatefulWidget {
  final String assetPath;
  final bool isSelected;
  final bool isPlaying;
  final bool hasSampleAudio;
  final VoidCallback? onTogglePlay;
  final Widget fallbackAvatar;
  final double size;

  const QfReciterAvatarWithSoundWave({
    super.key,
    required this.assetPath,
    required this.isSelected,
    required this.isPlaying,
    required this.hasSampleAudio,
    required this.onTogglePlay,
    required this.fallbackAvatar,
    this.size = 86.0,
  });

  @override
  State<QfReciterAvatarWithSoundWave> createState() =>
      _QfReciterAvatarWithSoundWaveState();
}

class _QfReciterAvatarWithSoundWaveState
    extends State<QfReciterAvatarWithSoundWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    if (widget.isPlaying) {
      _waveController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant QfReciterAvatarWithSoundWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        if (!_waveController.isAnimating) {
          _waveController.repeat();
        }
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scale = widget.size / 86.0;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: widget.isPlaying ? 1.0 : 0.0),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            onEnd: () {
              if (!widget.isPlaying && mounted) {
                _waveController.stop();
              }
            },
            builder: (context, morphValue, child) {
              if (morphValue <= 0.001 && !widget.isPlaying) {
                return CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _SmoothWaveBorderPainter(
                    animationValue: 0.0,
                    morphValue: 0.0,
                    isSelected: widget.isSelected,
                    accentColor: colors.accent,
                    edgeColor: colors.edge,
                    edgeSoftColor: colors.edgeSoft,
                    scale: scale,
                  ),
                );
              }

              return AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size(widget.size, widget.size),
                    painter: _SmoothWaveBorderPainter(
                      animationValue: _waveController.value,
                      morphValue: morphValue,
                      isSelected: widget.isSelected,
                      accentColor: colors.accent,
                      edgeColor: colors.edge,
                      edgeSoftColor: colors.edgeSoft,
                      scale: scale,
                    ),
                  );
                },
              );
            },
          ),
          Container(
            width: widget.size * (68.0 / 86.0),
            height: widget.size * (68.0 / 86.0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surface,
            ),
            padding: EdgeInsets.all(2.0 * scale),
            child: ClipOval(
              child: Image.asset(
                widget.assetPath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    widget.fallbackAvatar,
              ),
            ),
          ),
          if (widget.isSelected)
            Positioned(
              top: 2.0 * scale,
              right: 2.0 * scale,
              child: Container(
                width: 22.0 * scale,
                height: 22.0 * scale,
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 2.0 * scale),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4.0 * scale,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  LucideIcons.check,
                  size: 12.0 * scale,
                  color: colors.onAccent,
                ),
              ),
            ),
          if (widget.hasSampleAudio)
            Positioned(
              bottom: 2.0 * scale,
              right: 2.0 * scale,
              child: GestureDetector(
                onTap: widget.onTogglePlay,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 26.0 * scale,
                  height: 26.0 * scale,
                  decoration: BoxDecoration(
                    color: widget.isPlaying ? colors.accent : colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.isPlaying ? colors.accent : colors.edgeSoft,
                      width: 1.5 * scale,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 4.0 * scale,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.isPlaying ? LucideIcons.pause : LucideIcons.play,
                    size: 12.0 * scale,
                    color: widget.isPlaying ? colors.onAccent : colors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Painter kurva gelombang ombak melingkar yang mengalir halus tanpa sudut tajam.
///
/// Mendukung interpolasi morphing dari border lingkaran statis ke animasi
/// gelombang ombak aktif dengan efek pendaran cahaya (glow).
class _SmoothWaveBorderPainter extends CustomPainter {
  final double animationValue;
  final double morphValue;
  final bool isSelected;
  final Color accentColor;
  final Color edgeColor;
  final Color edgeSoftColor;

  /// Pengali semua ukuran, dari kanvas acuan 86.
  final double scale;

  _SmoothWaveBorderPainter({
    required this.animationValue,
    required this.morphValue,
    required this.isSelected,
    required this.accentColor,
    required this.edgeColor,
    required this.edgeSoftColor,
    required this.scale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final baseRadius = 36.5 * scale;

    final staticShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isSelected
          ? [
              accentColor,
              accentColor.withValues(alpha: 0.65),
              accentColor.withValues(alpha: 0.25),
            ]
          : [edgeColor, edgeSoftColor],
    ).createShader(Rect.fromCircle(center: center, radius: baseRadius));

    if (morphValue <= 0.001) {
      final staticBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isSelected ? 2.5 : 1.5) * scale
        ..shader = staticShader;
      canvas.drawCircle(center, baseRadius, staticBorderPaint);
      return;
    }

    if (morphValue < 0.999) {
      final transitionBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isSelected ? 2.5 : 1.5) * scale * (1.0 - morphValue)
        ..shader = staticShader;
      canvas.drawCircle(center, baseRadius, transitionBorderPaint);
    }

    final glowShader = RadialGradient(
      colors: [
        accentColor.withValues(alpha: 0.25 * morphValue),
        accentColor.withValues(alpha: 0.08 * morphValue),
        Colors.transparent,
      ],
      stops: const [0.70, 0.88, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: 43.0 * scale));
    canvas.drawCircle(center, 42.5 * scale, Paint()..shader = glowShader);

    final waveShader = SweepGradient(
      startAngle: 0.0,
      endAngle: 2.0 * math.pi,
      transform: GradientRotation(animationValue * 2.0 * math.pi),
      colors: [
        accentColor,
        const Color(0xFF86EFAC),
        const Color(0xFF22C55E),
        const Color(0xFF4ADE80),
        accentColor,
      ],
      stops: const [0.0, 0.35, 0.65, 0.85, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: 43.0 * scale));

    final breathe =
        0.65 + 0.35 * math.sin(animationValue * 2.0 * math.pi * 2.0);
    const sampleCount = 144;

    final outerWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * (2.0 * math.pi / sampleCount);
      final swell = math
          .sin(2.0 * theta + animationValue * 2.0 * math.pi)
          .abs();
      final dynamicAmp = 0.65 + (0.55 * swell * breathe);
      final wave = math.sin(10.0 * theta - animationValue * 2.0 * math.pi);
      final r =
          baseRadius +
          (2.2 * scale * morphValue) +
          (1.4 * scale * wave * dynamicAmp * morphValue);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        outerWavePath.moveTo(x, y);
      } else {
        outerWavePath.lineTo(x, y);
      }
    }
    outerWavePath.close();

    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, 1.2 * scale * morphValue)
      ..color = accentColor.withValues(alpha: 0.24 * morphValue);
    canvas.drawPath(outerWavePath, outerPaint);

    final mainWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * (2.0 * math.pi / sampleCount);
      final swell1 = math
          .sin(3.0 * theta + animationValue * 4.0 * math.pi)
          .abs();
      final swell2 = math
          .cos(2.0 * theta - animationValue * 2.0 * math.pi)
          .abs();
      final dynamicAmp = 0.60 + (0.45 * swell1) + (0.35 * swell2 * breathe);
      final wave1 = math.sin(8.0 * theta - animationValue * 2.0 * math.pi);
      final wave2 = math.cos(6.0 * theta + animationValue * 2.0 * math.pi);
      final r =
          baseRadius +
          ((1.8 * wave1 + 0.7 * wave2) * dynamicAmp * morphValue * scale);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        mainWavePath.moveTo(x, y);
      } else {
        mainWavePath.lineTo(x, y);
      }
    }
    mainWavePath.close();

    final neonGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, 3.5 * scale * morphValue)
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        math.max(0.5, 3.5 * scale * morphValue),
      )
      ..color = accentColor.withValues(alpha: 0.35 * morphValue);
    canvas.drawPath(mainWavePath, neonGlowPaint);

    final mainWavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, 2.2 * scale)
      ..strokeCap = StrokeCap.round
      ..shader = waveShader;
    canvas.drawPath(mainWavePath, mainWavePaint);

    final innerWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * (2.0 * math.pi / sampleCount);
      final wave = math.sin(7.0 * theta + animationValue * 2.0 * math.pi);
      final r =
          baseRadius -
          (0.6 * scale * morphValue) +
          (0.9 * scale * wave * breathe * morphValue);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        innerWavePath.moveTo(x, y);
      } else {
        innerWavePath.lineTo(x, y);
      }
    }
    innerWavePath.close();

    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, 1.0 * scale * morphValue)
      ..color = accentColor.withValues(alpha: 0.32 * morphValue);
    canvas.drawPath(innerWavePath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _SmoothWaveBorderPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.morphValue != morphValue ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.scale != scale;
  }
}
