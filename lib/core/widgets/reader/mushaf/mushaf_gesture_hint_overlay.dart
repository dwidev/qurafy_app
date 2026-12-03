import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../../extensions/context_extension.dart';
import '../../../design_system/spacing.dart';

/// Overlay full-screen panduan gestur mushaf dengan animasi clean, modern, & elegant.
///
/// Satu putaran menampilkan tiga gestur: geser kanan-kiri untuk pindah halaman,
/// cubit untuk memperbesar, dan ketuk dua kali untuk fokus ke baris. Tombol
/// mulai baru aktif setelah putaran pertama selesai.
class MushafGestureHintOverlay extends StatefulWidget {
  final VoidCallback onDismiss;

  const MushafGestureHintOverlay({super.key, required this.onDismiss});

  @override
  State<MushafGestureHintOverlay> createState() =>
      MushafGestureHintOverlayState();
}

class MushafGestureHintOverlayState extends State<MushafGestureHintOverlay>
    with SingleTickerProviderStateMixin {
  /// Satu putaran cukup lambat agar tiap gestur sempat dibaca sebelum berganti.
  static const Duration _loopDuration = Duration(milliseconds: 6600);

  late AnimationController _controller;
  bool _loopDone = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _loopDuration)
      ..addStatusListener(_onStatus)
      ..forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    if (!_loopDone) setState(() => _loopDone = true);
    // Ulang terus supaya semua gestur tetap terlihat selama panduan terbuka.
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _loopDone ? widget.onDismiss : null,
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
                    final phase = _GesturePhase.forValue(t);

                    double pinchSpread = 0.0;
                    double doubleTapPulse = 0.0;
                    double tapOpacity = 0.0;
                    double swipeOffset = 0.0;

                    switch (phase) {
                      case _GesturePhase.swipe:
                        swipeOffset = math.sin((t / 0.34) * 2 * math.pi);
                        break;
                      case _GesturePhase.pinch:
                        final p = ((t - 0.34) / 0.33).clamp(0.0, 1.0);
                        pinchSpread = math.sin(p * math.pi);
                        break;
                      case _GesturePhase.doubleTap:
                        final p = ((t - 0.67) / 0.33).clamp(0.0, 1.0);
                        if (p < 0.45) {
                          doubleTapPulse = p / 0.45;
                          tapOpacity = 1.0 - doubleTapPulse;
                        } else if (p > 0.52 && p < 0.97) {
                          doubleTapPulse = (p - 0.52) / 0.45;
                          tapOpacity = 1.0 - doubleTapPulse;
                        }
                        break;
                    }

                    return SizedBox(
                      width: 180,
                      height: 140,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (phase == _GesturePhase.doubleTap &&
                              tapOpacity > 0.02)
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
                            painter: _CleanGestureMotionPainter(
                              accentColor: colors.accent,
                              phase: phase,
                              pinchSpread: pinchSpread,
                              swipeOffset: swipeOffset,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: QurafySpacing.space5),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final phase = _GesturePhase.forValue(_controller.value);
                    return Column(
                      children: [
                        Text(
                          switch (phase) {
                            _GesturePhase.swipe =>
                              context.l10n.coreMushafHintSwipeTitle,
                            _GesturePhase.pinch =>
                              context.l10n.coreMushafHintPinchTitle,
                            _GesturePhase.doubleTap =>
                              context.l10n.coreMushafHintDoubleTapTitle,
                          },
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
                            switch (phase) {
                              _GesturePhase.swipe =>
                                context.l10n.coreMushafHintSwipeBody,
                              _GesturePhase.pinch =>
                                context.l10n.coreMushafHintPinchBody,
                              _GesturePhase.doubleTap =>
                                context.l10n.coreMushafHintDoubleTapBody,
                            },
                            textAlign: TextAlign.center,
                            style: typography.body.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 14.0,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: QurafySpacing.space8),
                InkWell(
                  onTap: _loopDone ? widget.onDismiss : null,
                  borderRadius: BorderRadius.circular(24),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space8,
                      vertical: QurafySpacing.space3,
                    ),
                    decoration: BoxDecoration(
                      color: _loopDone
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.35),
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
                      _loopDone
                          ? context.l10n.coreMushafHintStartReading
                          : context.l10n.coreMushafHintPreparing,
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

enum _GesturePhase {
  swipe,
  pinch,
  doubleTap;

  static _GesturePhase forValue(double t) {
    if (t < 0.34) return _GesturePhase.swipe;
    if (t < 0.67) return _GesturePhase.pinch;
    return _GesturePhase.doubleTap;
  }
}

/// CustomPainter untuk animasi visual gesture motion yang bersih, modern, dan presisi.
class _CleanGestureMotionPainter extends CustomPainter {
  final Color accentColor;
  final _GesturePhase phase;
  final double pinchSpread;
  final double swipeOffset;

  const _CleanGestureMotionPainter({
    required this.accentColor,
    required this.phase,
    this.pinchSpread = 0.0,
    this.swipeOffset = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    switch (phase) {
      case _GesturePhase.swipe:
        _paintSwipe(canvas, cx, cy);
        return;
      case _GesturePhase.pinch:
        _paintPinch(canvas, cx, cy);
        return;
      case _GesturePhase.doubleTap:
        _drawTouchPoint(canvas, Offset(cx, cy), accentColor);
        return;
    }
  }

  void _paintSwipe(Canvas canvas, double cx, double cy) {
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(cx - 52, cy), Offset(cx + 52, cy), trackPaint);

    final arrowPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(Offset(cx - 52, cy), Offset(cx - 40, cy - 8), arrowPaint);
    canvas.drawLine(Offset(cx - 52, cy), Offset(cx - 40, cy + 8), arrowPaint);
    canvas.drawLine(Offset(cx + 52, cy), Offset(cx + 40, cy - 8), arrowPaint);
    canvas.drawLine(Offset(cx + 52, cy), Offset(cx + 40, cy + 8), arrowPaint);

    _drawTouchPoint(canvas, Offset(cx + (swipeOffset * 40), cy), accentColor);
  }

  void _paintPinch(Canvas canvas, double cx, double cy) {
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
  bool shouldRepaint(covariant _CleanGestureMotionPainter oldDelegate) {
    return oldDelegate.pinchSpread != pinchSpread ||
        oldDelegate.swipeOffset != swipeOffset ||
        oldDelegate.phase != phase ||
        oldDelegate.accentColor != accentColor;
  }
}
