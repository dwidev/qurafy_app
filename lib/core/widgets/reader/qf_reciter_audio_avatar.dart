import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Avatar qari beranimasi border ombak cairan lembut yang memancar saat audio
/// murottal sedang diputar, dengan dukungan interaksi ketuk (mis. jeda/henti).
///
/// Dilengkapi [RepaintBoundary] dan precaching aset gambar untuk memastikan
/// animasi 60/120 FPS mulus tanpa flickering maupun overhead render berlebih.
class QfReciterAudioAvatar extends StatefulWidget {
  final int reciterId;
  final bool isPlaying;
  final double size;
  final VoidCallback? onTap;

  const QfReciterAudioAvatar({
    super.key,
    required this.reciterId,
    this.isPlaying = true,
    this.size = 36.0,
    this.onTap,
  });

  @override
  State<QfReciterAudioAvatar> createState() => _QfReciterAudioAvatarState();
}

class _QfReciterAudioAvatarState extends State<QfReciterAudioAvatar>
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(
      AssetImage('assets/images/reciters/${widget.reciterId}.jpg'),
      context,
    );
  }

  @override
  void didUpdateWidget(covariant QfReciterAudioAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reciterId != oldWidget.reciterId) {
      precacheImage(
        AssetImage('assets/images/reciters/${widget.reciterId}.jpg'),
        context,
      );
    }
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
    final avatarDiameter = widget.size * (68.0 / 86.0);

    final avatar = RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0.0,
                end: widget.isPlaying ? 1.0 : 0.0,
              ),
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
                    painter: _AvatarWavePainter(
                      animationValue: 0.0,
                      morphValue: 0.0,
                      accentColor: colors.accent,
                      edgeColor: colors.edge,
                      edgeSoftColor: colors.edgeSoft,
                    ),
                  );
                }

                return AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) {
                    return CustomPaint(
                      size: Size(widget.size, widget.size),
                      painter: _AvatarWavePainter(
                        animationValue: _waveController.value,
                        morphValue: morphValue,
                        accentColor: colors.accent,
                        edgeColor: colors.edge,
                        edgeSoftColor: colors.edgeSoft,
                      ),
                    );
                  },
                );
              },
            ),
            Container(
              width: avatarDiameter,
              height: avatarDiameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.surface,
              ),
              padding: const EdgeInsets.all(1.0),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/reciters/${widget.reciterId}.jpg',
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: colors.edgeSoft,
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.mic,
                      size: avatarDiameter * 0.5,
                      color: colors.muted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.onTap != null) {
      return Tooltip(
        message: context.l10n.coreStopMurottalTooltip,
        child: GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: avatar,
        ),
      );
    }

    return avatar;
  }
}

/// Painter efek gelombang ombak radial avatar yang terskala proporsional
/// terhadap ukuran wadahnya.
class _AvatarWavePainter extends CustomPainter {
  final double animationValue;
  final double morphValue;
  final Color accentColor;
  final Color edgeColor;
  final Color edgeSoftColor;

  _AvatarWavePainter({
    required this.animationValue,
    required this.morphValue,
    required this.accentColor,
    required this.edgeColor,
    required this.edgeSoftColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final s = size.width / 86.0;
    final baseRadius = 36.5 * s;

    final staticShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        accentColor,
        accentColor.withValues(alpha: 0.65),
        accentColor.withValues(alpha: 0.25),
      ],
    ).createShader(Rect.fromCircle(center: center, radius: baseRadius));

    if (morphValue <= 0.001) {
      final staticBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * s
        ..shader = staticShader;
      canvas.drawCircle(center, baseRadius, staticBorderPaint);
      return;
    }

    if (morphValue < 0.999) {
      final transitionBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.0 * s) * (1.0 - morphValue)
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
    ).createShader(Rect.fromCircle(center: center, radius: 43.0 * s));
    canvas.drawCircle(center, 42.5 * s, Paint()..shader = glowShader);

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
    ).createShader(Rect.fromCircle(center: center, radius: 43.0 * s));

    final breathe =
        0.65 + 0.35 * math.sin(animationValue * 2.0 * math.pi * 2.0);
    final sampleCount = size.width > 60 ? 120 : 48;
    final angleStep = 2.0 * math.pi / sampleCount;
    final animTheta = animationValue * 2.0 * math.pi;

    final outerWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * angleStep;
      final swell = math.sin(2.0 * theta + animTheta).abs();
      final dynamicAmp = 0.65 + (0.55 * swell * breathe);
      final wave = math.sin(10.0 * theta - animTheta);
      final r =
          baseRadius +
          (2.2 * s * morphValue) +
          (1.4 * s * wave * dynamicAmp * morphValue);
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
      ..strokeWidth = math.max(1.0, 1.2 * s * morphValue)
      ..color = accentColor.withValues(alpha: 0.24 * morphValue);
    canvas.drawPath(outerWavePath, outerPaint);

    final mainWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * angleStep;
      final swell1 = math.sin(3.0 * theta + animTheta * 2.0).abs();
      final swell2 = math.cos(2.0 * theta - animTheta).abs();
      final dynamicAmp = 0.60 + (0.45 * swell1) + (0.35 * swell2 * breathe);
      final wave1 = math.sin(8.0 * theta - animTheta);
      final wave2 = math.cos(6.0 * theta + animTheta);
      final r =
          baseRadius +
          ((1.8 * wave1 + 0.7 * wave2) * s * dynamicAmp * morphValue);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        mainWavePath.moveTo(x, y);
      } else {
        mainWavePath.lineTo(x, y);
      }
    }
    mainWavePath.close();

    final mainPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, 2.0 * s * morphValue)
      ..shader = waveShader;
    canvas.drawPath(mainWavePath, mainPaint);
  }

  @override
  bool shouldRepaint(covariant _AvatarWavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.morphValue != morphValue ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.edgeColor != edgeColor ||
        oldDelegate.edgeSoftColor != edgeSoftColor;
  }
}
