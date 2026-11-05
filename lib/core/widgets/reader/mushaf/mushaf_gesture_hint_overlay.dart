import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../../extensions/context_extension.dart';
import '../../../design_system/spacing.dart';

/// Overlay full-screen panduan gestur mushaf dengan animasi clean, modern, & elegant.
class MushafGestureHintOverlay extends StatefulWidget {
  final VoidCallback onDismiss;

  const MushafGestureHintOverlay({super.key, required this.onDismiss});

  @override
  State<MushafGestureHintOverlay> createState() =>
      MushafGestureHintOverlayState();
}

class MushafGestureHintOverlayState extends State<MushafGestureHintOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onDismiss,
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space6),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final t = _controller.value;
                    double pinchSpread = 0.0;
                    double doubleTapPulse = 0.0;
                    double tapOpacity = 0.0;
                    bool isPinchPhase = t < 0.52;

                    if (isPinchPhase) {
                      final p = t / 0.52;
                      pinchSpread = math.sin(p * math.pi);
                    } else {
                      final p = (t - 0.52) / 0.48;
                      if (p < 0.45) {
                        doubleTapPulse = p / 0.45;
                        tapOpacity = 1.0 - doubleTapPulse;
                      } else if (p > 0.52 && p < 0.97) {
                        doubleTapPulse = (p - 0.52) / 0.45;
                        tapOpacity = 1.0 - doubleTapPulse;
                      }
                    }

                    return SizedBox(
                      width: 180,
                      height: 140,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (!isPinchPhase && tapOpacity > 0.02)
                            Container(
                              width: 32 + (doubleTapPulse * 54),
                              height: 32 + (doubleTapPulse * 54),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.accent.withValues(
                                    alpha: tapOpacity * 0.85,
                                  ),
                                  width: 2.0,
                                ),
                              ),
                            ),
                          CustomPaint(
                            size: const Size(180, 140),
                            painter: CleanGestureMotionPainter(
                              accentColor: colors.accent,
                              pinchSpread: pinchSpread,
                              isPinchPhase: isPinchPhase,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: QurafySpacing.space5),
                Text(
                  'Perbesar Halaman Mushaf',
                  textAlign: TextAlign.center,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 20.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                  ),
                  child: Text(
                    'Cubit 2 jari untuk memperbesar ayat,\natau ketuk 2× untuk fokus langsung ke baris.',
                    textAlign: TextAlign.center,
                    style: typography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 14.0,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space8),
                InkWell(
                  onTap: widget.onDismiss,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space8,
                      vertical: QurafySpacing.space3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.20),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      'Mulai Membaca',
                      style: typography.body.copyWith(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// CustomPainter untuk animasi visual gesture motion yang bersih, modern, dan presisi.
class CleanGestureMotionPainter extends CustomPainter {
  final Color accentColor;
  final double pinchSpread;
  final bool isPinchPhase;

  const CleanGestureMotionPainter({
    required this.accentColor,
    required this.pinchSpread,
    required this.isPinchPhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    if (isPinchPhase) {
      final offsetDist = 22.0 + (pinchSpread * 32.0);
      final p1 = Offset(cx - offsetDist * 0.8, cy + offsetDist * 0.7);
      final p2 = Offset(cx + offsetDist * 0.8, cy - offsetDist * 0.7);

      final trackPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawLine(p1, p2, trackPaint);

      final arrowPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final p1Out = Offset(p1.dx - 12, p1.dy + 10);
      canvas.drawLine(p1, p1Out, arrowPaint);
      canvas.drawLine(Offset(p1Out.dx + 6, p1Out.dy), p1Out, arrowPaint);
      canvas.drawLine(Offset(p1Out.dx, p1Out.dy - 6), p1Out, arrowPaint);

      final p2Out = Offset(p2.dx + 12, p2.dy - 10);
      canvas.drawLine(p2, p2Out, arrowPaint);
      canvas.drawLine(Offset(p2Out.dx - 6, p2Out.dy), p2Out, arrowPaint);
      canvas.drawLine(Offset(p2Out.dx, p2Out.dy + 6), p2Out, arrowPaint);

      _drawTouchPoint(canvas, p1, accentColor);
      _drawTouchPoint(canvas, p2, accentColor);
    } else {
      _drawTouchPoint(canvas, Offset(cx, cy), accentColor);
    }
  }

  void _drawTouchPoint(Canvas canvas, Offset pos, Color color) {
    canvas.drawCircle(
      pos,
      14.0,
      Paint()
        ..color = color.withValues(alpha: 0.20)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      pos,
      14.0,
      Paint()
        ..color = color.withValues(alpha: 0.60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      pos,
      6.0,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CleanGestureMotionPainter oldDelegate) {
    return oldDelegate.pinchSpread != pinchSpread ||
        oldDelegate.isPinchPhase != isPinchPhase ||
        oldDelegate.accentColor != accentColor;
  }
}
