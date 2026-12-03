import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/qibla_direction.dart';

/// Kompas bezel: cincin penuh, busur aksen dari utara ke sudut kiblat, dan
/// ikon Ka'bah di ujung busur. Cincin berdenyut sekali tiap kali ponsel masuk
/// rentang tepat menghadap kiblat, dan foto Ka'bah muncul di belakang dial.
///
/// Foto latar: `assets/images/kaaba.jpg` — "Kaaba Al-Musharrafah"
/// (LaachirDeeper, Wikimedia Commons, CC0).
class QiblaCompassDial extends StatefulWidget {
  final QiblaDirection direction;
  final double heading;

  const QiblaCompassDial({
    super.key,
    required this.direction,
    required this.heading,
  });

  @override
  State<QiblaCompassDial> createState() => _QiblaCompassDialState();
}

class _QiblaCompassDialState extends State<QiblaCompassDial>
    with TickerProviderStateMixin {
  late final AnimationController _confirm = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  /// Denyut berulang selama ponsel tetap menghadap kiblat: cincin keluar dari
  /// tepi dial tiap 1,6 detik sebagai penanda "kamu sedang di arah ini".
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  late final Listenable _repaint = Listenable.merge([_confirm, _pulse]);

  bool _wasAligned = false;

  bool get _isAligned => widget.direction.isAligned(widget.heading);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant QiblaCompassDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    final aligned = _isAligned;
    if (aligned && !_wasAligned) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _confirm.value = 1.0;
      } else {
        _confirm.forward(from: 0.0);
        HapticFeedback.vibrate();
      }
    }
    _wasAligned = aligned;
    _syncPulse();
  }

  /// Denyut hanya hidup saat tepat menghadap kiblat dan pengguna tidak meminta
  /// animasi dimatikan.
  void _syncPulse() {
    final shouldPulse = _isAligned && !MediaQuery.disableAnimationsOf(context);
    if (shouldPulse == _pulse.isAnimating) return;
    if (shouldPulse) {
      _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0.0;
    }
  }

  @override
  void dispose() {
    _confirm.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final dialSize = math.min(context.mediaQuery.size.width - 48.0, 340.0);
    final aligned = _isAligned;
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 450);

    return AnimatedBuilder(
      animation: _repaint,
      builder: (context, _) {
        final size = dialSize;
        final center = Offset(size / 2.0, size / 2.0);
        final radius = size / 2.0 - 2.0;
        final markerAngle =
            (widget.direction.bearing - widget.heading) * math.pi / 180.0;
        final markerCenter =
            center +
            Offset(math.sin(markerAngle), -math.cos(markerAngle)) *
                (radius - 26.0);

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: Center(
                  child: AnimatedScale(
                    scale: aligned ? 1.0 : 0.9,
                    duration: fade,
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: aligned ? 1.0 : 0.0,
                      duration: fade,
                      child: ClipOval(
                        child: SizedBox(
                          width: size * 0.64,
                          height: size * 0.64,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/images/kaaba.jpg',
                                fit: BoxFit.cover,
                                alignment: Alignment.center,
                              ),
                              ColoredBox(
                                color: colors.paper.withValues(alpha: 0.45),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _CompassPainter(
                    bearing: widget.direction.bearing,
                    heading: widget.heading,
                    aligned: aligned,
                    confirm: _confirm.value,
                    pulse: _pulse.value,
                    northLabel: l10n.qiblaNorthCardinal,
                    colors: colors,
                  ),
                ),
              ),
              Positioned(
                left: markerCenter.dx - 16.0,
                top: markerCenter.dy - 16.0,
                child: _KaabaMark(
                  size: 32.0,
                  glow: aligned
                      ? math.max(
                          0.35,
                          Curves.easeOutCubic.transform(_confirm.value),
                        )
                      : 0.0,
                  pop: aligned ? _confirm.value : 0.0,
                  colors: colors,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${widget.heading.round() % 360}',
                            style: typography.heading.copyWith(
                              color: colors.ink,
                              fontSize: 54.0,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -2.0,
                              height: 1.0,
                            ),
                          ),
                          Text(
                            '°',
                            style: typography.heading.copyWith(
                              color: colors.muted,
                              fontSize: 22.0,
                              fontWeight: FontWeight.w400,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    Text(
                      l10n.qiblaHeadingLabel,
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Penanda Ka'bah: foto Ka'bah berbingkai bulat `surface`, berbayang hijau
/// saat ponsel tepat menghadap kiblat.
///
/// Foto: `assets/images/kaaba_mark.jpg` — "Kaaba in 2024 (II)" oleh
/// Bjelica, Wikimedia Commons, CC0.
class _KaabaMark extends StatelessWidget {
  final double size;

  /// 0 → 1 → 0 sepanjang animasi konfirmasi; memantulkan ikon sekali.
  final double pop;
  final double glow;
  final QurafyColors colors;

  const _KaabaMark({
    required this.size,
    required this.glow,
    required this.pop,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final bounce = pop > 0 && pop < 1 ? math.sin(math.pi * pop) : 0.0;

    return Transform.scale(
      scale: 1.0 + 0.16 * bounce,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size,
        padding: const EdgeInsets.all(6.0),
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          boxShadow: [
            if (glow > 0)
              BoxShadow(
                color: colors.accent.withValues(alpha: 0.45 * glow),
                blurRadius: 16.0 + 12.0 * glow,
                spreadRadius: 1.0 + 4.0 * glow,
              ),
            BoxShadow(
              color: colors.ink.withValues(alpha: 0.08),
              blurRadius: 10.0,
              offset: const Offset(0.0, 3.0),
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/images/kaaba_mark.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({
    required this.bearing,
    required this.heading,
    required this.aligned,
    required this.confirm,
    required this.pulse,
    required this.northLabel,
    required this.colors,
  });

  final double bearing;
  final double heading;
  final bool aligned;
  final double confirm;

  /// Fase denyut berulang 0..1 selama ponsel tetap di arah kiblat.
  final double pulse;
  final String northLabel;
  final QurafyColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2.0 - 2.0;
    final arcRadius = radius - 26.0;

    for (var i = 0; i < 120; i++) {
      final angle = i * math.pi / 60.0;
      final direction = Offset(math.sin(angle), -math.cos(angle));
      final isCardinal = i % 30 == 0;
      final isMedium = i % 5 == 0;
      final length = isCardinal ? 14.0 : (isMedium ? 8.0 : 3.0);

      canvas.drawLine(
        center + direction * (radius - 1.0),
        center + direction * (radius - 1.0 - length),
        Paint()
          ..strokeWidth = isCardinal ? 1.2 : 1.0
          ..color = isCardinal
              ? colors.muted
              : isMedium
              ? colors.edge
              : colors.edgeSoft,
      );
    }

    final burst = aligned && confirm < 1.0 ? math.sin(math.pi * confirm) : 0.0;

    if (aligned) {
      for (var ring = 0; ring < 2; ring++) {
        final localT = (pulse + ring * 0.5) % 1.0;
        if (localT >= 1.0) continue;

        canvas.drawCircle(
          center,
          radius + 22.0 * Curves.easeOutCubic.transform(localT),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = colors.accent.withValues(alpha: 0.32 * (1.0 - localT)),
        );
      }
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = aligned ? 1.0 + 0.8 * burst : 1.0
        ..color = colors.edgeSoft,
    );

    final startAngle = -math.pi / 2.0 - heading * math.pi / 180.0;
    final sweep = bearing * math.pi / 180.0;
    if (sweep > 0.01) {
      final arcRect = Rect.fromCircle(center: center, radius: arcRadius);
      final arcColor = aligned ? colors.accent : colors.edge;

      canvas.drawArc(
        arcRect,
        startAngle,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = aligned ? 2.0 + 1.2 * burst : 2.0
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            startAngle: startAngle,
            endAngle: startAngle + sweep,
            colors: [
              arcColor.withValues(alpha: 0.0),
              arcColor.withValues(alpha: aligned ? 0.7 : 0.5),
              arcColor,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(arcRect),
      );
    }

    _cardinalLetter(
      canvas,
      center,
      radius - 40.0,
      northLabel,
      -heading,
      colors,
    );
  }

  void _cardinalLetter(
    Canvas canvas,
    Offset center,
    double distance,
    String letter,
    double degrees,
    QurafyColors colors,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: letter,
        style: TextStyle(
          color: colors.muted,
          fontSize: 11.0,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final angle = degrees * math.pi / 180.0;
    final position =
        center +
        Offset(math.sin(angle), -math.cos(angle)) * distance -
        Offset(painter.width / 2.0, painter.height / 2.0);
    painter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.heading != heading ||
      oldDelegate.aligned != aligned ||
      oldDelegate.confirm != confirm ||
      oldDelegate.pulse != pulse ||
      oldDelegate.bearing != bearing ||
      oldDelegate.northLabel != northLabel ||
      oldDelegate.colors != colors;
}
