import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Layar arah kiblat dengan kompas bezel: satu lingkaran penuh, busur aksen
/// yang menyapu dari utara ke sudut kiblat, dan ikon Ka'bah di ujung busur.
///
/// Dial masih diputar dengan geseran jari, bukan sensor, dan bearing belum
/// dihitung dari koordinat pengguna.
///
/// Ikon Ka'bah memakai glyph `kaaba` dari Font Awesome Free 6.6.0 (CC BY 4.0,
/// https://fontawesome.com/icons/kaaba). Path-nya ditanam langsung sebagai
/// `Path` supaya tidak perlu menambah dependency.
///
/// shortcut: heading dari geseran jari, ganti ke sensor kompas (mis.
/// `flutter_compass`) dan bearing `Qibla` dari `adhan` + `geolocator` saat
/// logika disambungkan.
class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage>
    with SingleTickerProviderStateMixin {
  static const double _bearing = 295.15;

  /// Selisih sudut yang masih dianggap "tepat menghadap kiblat".
  static const double _alignedTolerance = 4.0;

  /// Satu tarikan napas saat ponsel baru saja tepat menghadap kiblat: cincin
  /// berdenyut keluar, ikon Ka'bah memantul sekali, lalu diam.
  late final AnimationController _confirm = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  double _heading = 0.0;

  bool get _isAligned {
    final diff = (_heading - _bearing).abs() % 360.0;
    return math.min(diff, 360.0 - diff) <= _alignedTolerance;
  }

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  void _onDrag(DragUpdateDetails details) {
    final wasAligned = _isAligned;
    setState(() => _heading = (_heading + details.delta.dx * 0.6) % 360.0);
    if (!wasAligned && _isAligned) _confirm.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final dialSize = math.min(context.mediaQuery.size.width - 48.0, 340.0);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Arah Kiblat',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      backgroundColor: colors.paper,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            AnimatedBuilder(
              animation: _confirm,
              builder: (context, _) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: _onDrag,
                child: SizedBox(
                  width: dialSize,
                  height: dialSize,
                  child: _CompassDial(
                    bearing: _bearing,
                    heading: _heading,
                    aligned: _isAligned,
                    confirm: Curves.easeOutCubic.transform(_confirm.value),
                    colors: colors,
                    typography: typography,
                  ),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _isAligned
                    ? 'Tepat menghadap kiblat'
                    : 'Geser kompas ke arah Ka\'bah',
                key: ValueKey(_isAligned),
                style: typography.body.copyWith(
                  color: _isAligned ? colors.accent : colors.muted,
                  fontSize: 13.0,
                  fontWeight: _isAligned ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space6,
                0,
                QurafySpacing.space6,
                QurafySpacing.space5,
              ),
              child: Column(
                children: [
                  _MetaRow(label: 'Lokasi', value: 'Menunggu lokasi'),
                  const SizedBox(height: QurafySpacing.space3),
                  _MetaRow(
                    label: 'Sudut kiblat',
                    value: '${_bearing.toStringAsFixed(2)}° dari utara',
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  Text(
                    'Jauhkan ponsel dari logam dan magnet. Bila arah '
                    'terasa melenceng, gerakkan ponsel membentuk angka 8.',
                    textAlign: TextAlign.center,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris informasi tanpa kartu: label tenang di kiri, nilai di kanan.
class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Kompas bezel: cincin penuh, busur kiblat, dan angka arah hadap di tengah.
class _CompassDial extends StatelessWidget {
  final double bearing;
  final double heading;
  final bool aligned;
  final double confirm;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _CompassDial({
    required this.bearing,
    required this.heading,
    required this.aligned,
    required this.confirm,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final center = size.center(Offset.zero);
        final radius = size.shortestSide / 2.0 - 2.0;
        final markerAngle = (bearing - heading) * math.pi / 180.0;
        final markerCenter =
            center +
            Offset(math.sin(markerAngle), -math.cos(markerAngle)) *
                (radius - 26.0);

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CompassPainter(
                  bearing: bearing,
                  heading: heading,
                  aligned: aligned,
                  confirm: confirm,
                  colors: colors,
                ),
              ),
            ),
            Positioned(
              left: markerCenter.dx - 16.0,
              top: markerCenter.dy - 16.0,
              child: _KaabaMark(
                size: 32.0,
                glow: aligned ? math.max(0.35, confirm) : 0.0,
                pop: aligned ? confirm : 0.0,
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
                          '${heading.round()}',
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
                    'arah hadap',
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Penanda Ka'bah: glyph Font Awesome berwarna tinta di dalam bidang bulat
/// `surface`, berbayang hijau saat ponsel tepat menghadap kiblat.
class _KaabaMark extends StatelessWidget {
  final double size;
  final double glow;

  /// 0 → 1 → 0 sepanjang animasi konfirmasi; dipakai untuk memantulkan ikon.
  final double pop;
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
        child: CustomPaint(painter: _KaabaPainter(color: colors.ink)),
      ),
    );
  }
}

class _KaabaPainter extends CustomPainter {
  _KaabaPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 576.0, size.height / 512.0);
    canvas.drawPath(_kaabaPath(), Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KaabaPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({
    required this.bearing,
    required this.heading,
    required this.aligned,
    required this.confirm,
    required this.colors,
  });

  final double bearing;
  final double heading;
  final bool aligned;
  final double confirm;
  final QurafyColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2.0 - 2.0;
    final arcRadius = radius - 26.0;

    // Bezel seperti penggaris: garis kecil tiap 3° di antara garis 15°, dan
    // garis paling panjang di empat mata angin.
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
        final localT = ((confirm - ring * 0.18) / 0.82).clamp(0.0, 1.0);
        if (localT <= 0.0 || localT >= 1.0) continue;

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

      // Gradasi sepanjang busur: pudar di utara, paling pekat di ujung tempat
      // ikon Ka'bah berdiri.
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

    _cardinalLetter(canvas, center, radius - 40.0, 'U', -heading, colors);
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
      oldDelegate.bearing != bearing ||
      oldDelegate.colors != colors;
}

/// Glyph `kaaba` Font Awesome Free 6.6.0 pada grid 576 × 512.
Path _kaabaPath() {
  return Path()
    ..moveTo(60, 120)
    ..lineTo(288, 191.2)
    ..lineTo(516, 120)
    ..lineTo(288, 48.8)
    ..close()
    ..moveTo(278.5, 1.5)
    ..cubicTo(284.7, -0.4, 291.4, -0.4, 297.6, 1.5)
    ..lineTo(553.6, 81.5)
    ..cubicTo(566.9, 85.6, 576, 98, 576, 112)
    ..lineTo(576, 128)
    ..lineTo(576, 149.2)
    ..lineTo(292.8, 237.7)
    ..cubicTo(289.7, 238.7, 286.4, 238.7, 283.3, 237.7)
    ..lineTo(0, 149.2)
    ..lineTo(0, 128)
    ..lineTo(0, 112)
    ..cubicTo(0, 98, 9.1, 85.6, 22.5, 81.5)
    ..lineTo(278.5, 1.5)
    ..close()
    ..moveTo(302.4, 268.3)
    ..lineTo(576, 182.8)
    ..lineTo(576, 229.3)
    ..lineTo(523.2, 245.8)
    ..cubicTo(514.8, 248.4, 510.1, 257.4, 512.7, 265.8)
    ..cubicTo(515.3, 274.2, 524.3, 278.9, 532.7, 276.3)
    ..lineTo(576, 262.8)
    ..lineTo(576, 400)
    ..cubicTo(576, 414, 566.9, 426.4, 553.5, 430.5)
    ..lineTo(297.5, 510.5)
    ..cubicTo(291.3, 512.4, 284.6, 512.4, 278.4, 510.5)
    ..lineTo(22.4, 430.5)
    ..cubicTo(9.1, 426.4, 0, 414, 0, 400)
    ..lineTo(0, 262.8)
    ..lineTo(43.2, 276.3)
    ..cubicTo(51.6, 278.9, 60.6, 274.2, 63.2, 265.8)
    ..cubicTo(65.8, 257.4, 61.1, 248.4, 52.7, 245.8)
    ..lineTo(0, 229.2)
    ..lineTo(0, 182.7)
    ..lineTo(273.7, 268.2)
    ..cubicTo(283, 271.1, 293, 271.1, 302.3, 268.2)
    ..close()
    ..moveTo(116.8, 265.6)
    ..cubicTo(108.4, 263, 99.4, 267.7, 96.8, 276.1)
    ..cubicTo(94.2, 284.5, 98.9, 293.5, 107.3, 296.1)
    ..lineTo(171.3, 316.1)
    ..cubicTo(179.7, 318.7, 188.7, 314, 191.3, 305.6)
    ..cubicTo(193.9, 297.2, 189.2, 288.2, 180.8, 285.6)
    ..close()
    ..moveTo(468.8, 296.1)
    ..cubicTo(477.2, 293.5, 481.9, 284.5, 479.3, 276.1)
    ..cubicTo(476.7, 267.7, 467.7, 263, 459.3, 265.6)
    ..lineTo(395.3, 285.6)
    ..cubicTo(386.9, 288.2, 382.2, 297.2, 384.8, 305.6)
    ..cubicTo(387.4, 314, 396.4, 318.7, 404.8, 316.1)
    ..close()
    ..moveTo(244.8, 305.6)
    ..cubicTo(236.4, 303, 227.4, 307.7, 224.8, 316.1)
    ..cubicTo(222.2, 324.5, 226.9, 333.5, 235.3, 336.1)
    ..lineTo(273.8, 348.1)
    ..cubicTo(283.1, 351, 293.1, 351, 302.4, 348.1)
    ..lineTo(340.9, 336.1)
    ..cubicTo(349.3, 333.5, 354, 324.5, 351.4, 316.1)
    ..cubicTo(348.8, 307.7, 339.8, 303, 331.4, 305.6)
    ..lineTo(292.9, 317.6)
    ..cubicTo(289.8, 318.6, 286.5, 318.6, 283.4, 317.6)
    ..close();
}
