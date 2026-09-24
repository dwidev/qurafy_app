import 'dart:math' as math;

import 'package:flutter/material.dart';

class EmojiRainAnimation extends StatefulWidget {
  final String emoji;
  final VoidCallback? onFinished;
  final Duration duration;

  const EmojiRainAnimation({
    super.key,
    required this.emoji,
    this.onFinished,
    this.duration = const Duration(milliseconds: 3200),
  });

  @override
  State<EmojiRainAnimation> createState() => _EmojiRainAnimationState();
}

class _RainDrop {
  final double xFraction; // 0.0 - 1.0 of screen width
  final double startDelay; // 0.0 - 0.4 progress delay
  final double speedFactor; // 0.8 - 1.4
  final double swayAmplitude; // Horizontal wobble in px
  final double swayFrequency;
  final double rotationSpeed;
  final double baseScale;

  _RainDrop({
    required this.xFraction,
    required this.startDelay,
    required this.speedFactor,
    required this.swayAmplitude,
    required this.swayFrequency,
    required this.rotationSpeed,
    required this.baseScale,
  });
}

class _EmojiRainAnimationState extends State<EmojiRainAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_RainDrop> _drops;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();

    _drops = List.generate(42, (index) {
      return _RainDrop(
        xFraction: _random.nextDouble(),
        startDelay: _random.nextDouble() * 0.38,
        speedFactor: 0.85 + _random.nextDouble() * 0.5,
        swayAmplitude: 12.0 + _random.nextDouble() * 24.0,
        swayFrequency: 1.5 + _random.nextDouble() * 2.0,
        rotationSpeed: (_random.nextDouble() - 0.5) * 5.0,
        baseScale: 0.75 + _random.nextDouble() * 0.55,
      );
    });

    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished?.call();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          if (!_controller.isAnimating && _controller.value == 1.0) {
            return const SizedBox.shrink();
          }

          return CustomPaint(
            size: Size.infinite,
            painter: _EmojiRainPainter(
              emoji: widget.emoji,
              drops: _drops,
              progress: _controller.value,
            ),
          );
        },
      ),
    );
  }
}

class _EmojiRainPainter extends CustomPainter {
  final String emoji;
  final List<_RainDrop> drops;
  final double progress;

  _EmojiRainPainter({
    required this.emoji,
    required this.drops,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;

    for (final drop in drops) {
      if (progress < drop.startDelay) continue;

      final dropProgress =
          ((progress - drop.startDelay) /
                  (1.0 - drop.startDelay) *
                  drop.speedFactor)
              .clamp(0.0, 1.2);

      if (dropProgress > 1.1) continue;

      // Vertical movement from above screen (-40) to below screen (height + 60)
      final totalDistance = size.height + 120.0;
      final y = -40.0 + (dropProgress * totalDistance);

      // Horizontal sway (sine wave)
      final sway =
          math.sin(dropProgress * drop.swayFrequency * 2 * math.pi) *
          drop.swayAmplitude;
      final x = (drop.xFraction * size.width) + sway;

      // Opacity: fade in quickly at top, fade out gently as it approaches bottom
      double opacity = 1.0;
      if (dropProgress < 0.08) {
        opacity = dropProgress / 0.08;
      } else if (dropProgress > 0.85) {
        opacity = ((1.05 - dropProgress) / 0.20).clamp(0.0, 1.0);
      }

      if (opacity <= 0.0) continue;

      final textSpan = TextSpan(
        text: emoji,
        style: TextStyle(
          fontSize: 26.0 * drop.baseScale,
          color: Colors.white.withValues(alpha: opacity),
        ),
      );

      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(drop.rotationSpeed * dropProgress);
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _EmojiRainPainter oldDelegate) => true;
}
