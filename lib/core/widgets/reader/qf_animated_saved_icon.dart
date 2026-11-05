import 'dart:math' as math;

import 'package:flutter/material.dart';

enum QfSavedIconType { favorite, bookmark }

enum _Phase { idle, activating, deactivating, revealing }

/// Ikon favorit/bookmark beranimasi yang dipakai daftar ayat dan mushaf.
///
/// Animasi dijalankan oleh satu [AnimationController] per ikon dan digambar
/// lewat [CustomPainter] yang di-repaint langsung oleh controller — tidak ada
/// `setState` per frame, dan setiap ikon dibungkus [RepaintBoundary] supaya
/// animasi satu ayat tidak memicu repaint seluruh daftar.
class QfAnimatedSavedIcon extends StatefulWidget {
  final QfSavedIconType type;
  final bool isActive;
  final double size;
  final Color activeColor;
  final Color inactiveColor;

  /// Saat `false` (mushaf), ikon hilang sepenuhnya ketika tidak aktif. Saat
  /// `true` (daftar ayat), ikon tampil sebagai outline abu.
  final bool hideWhenInactive;

  const QfAnimatedSavedIcon({
    super.key,
    required this.type,
    required this.isActive,
    required this.size,
    required this.activeColor,
    required this.inactiveColor,
    this.hideWhenInactive = false,
  });

  @override
  State<QfAnimatedSavedIcon> createState() => _QfAnimatedSavedIconState();
}

class _QfAnimatedSavedIconState extends State<QfAnimatedSavedIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  _Phase _phase = _Phase.idle;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;

    // Setelah belahan memudar, outline abu muncul perlahan (slow in), bukan
    // langsung "pop" ke bentuk penuh.
    if (_phase == _Phase.deactivating && !widget.hideWhenInactive) {
      setState(() => _phase = _Phase.revealing);
      _controller.duration = const Duration(milliseconds: 300);
      _controller.forward(from: 0.0);
      return;
    }

    setState(() => _phase = _Phase.idle);
  }

  @override
  void didUpdateWidget(covariant QfAnimatedSavedIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive == widget.isActive) return;

    _phase = widget.isActive ? _Phase.activating : _Phase.deactivating;
    _controller.duration = Duration(
      milliseconds: widget.type == QfSavedIconType.favorite
          ? (widget.isActive ? 650 : 1100)
          : 700,
    );
    _controller.forward(from: 0.0);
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
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _SavedIconPainter(
            controller: _controller,
            type: widget.type,
            isActive: widget.isActive,
            phase: _phase,
            activeColor: widget.activeColor,
            inactiveColor: widget.inactiveColor,
            hideWhenInactive: widget.hideWhenInactive,
          ),
        ),
      ),
    );
  }
}

class _SavedIconPainter extends CustomPainter {
  final Animation<double> controller;
  final QfSavedIconType type;
  final bool isActive;
  final _Phase phase;
  final Color activeColor;
  final Color inactiveColor;
  final bool hideWhenInactive;

  _SavedIconPainter({
    required this.controller,
    required this.type,
    required this.isActive,
    required this.phase,
    required this.activeColor,
    required this.inactiveColor,
    required this.hideWhenInactive,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    final value = controller.value;

    switch (phase) {
      case _Phase.activating:
        if (type == QfSavedIconType.favorite) {
          _paintFavoriteActivation(canvas, size, value);
        } else {
          _paintBookmarkActivation(canvas, size, value);
        }
        return;
      case _Phase.deactivating:
        if (type == QfSavedIconType.favorite) {
          _paintFavoriteDeactivation(canvas, size, value);
        } else {
          _paintBookmarkDeactivation(canvas, size, value);
        }
        return;
      case _Phase.revealing:
        _paintInactiveOutline(canvas, size, value);
        return;
      case _Phase.idle:
        if (isActive) {
          if (type == QfSavedIconType.favorite) {
            _paintHeart(canvas, size, _heartPath(size), activeColor, 1.0);
          } else {
            canvas.drawPath(_bookmarkPath(size), _fillPaint(activeColor));
          }
        } else if (!hideWhenInactive) {
          _paintInactiveOutline(canvas, size);
        }
    }
  }

  Paint _fillPaint(Color color, [double opacity = 1.0]) {
    return Paint()
      ..color = color.withValues(alpha: color.a * opacity)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
  }

  Paint _strokePaint(Color color, double width, [double opacity = 1.0]) {
    return Paint()
      ..color = color.withValues(alpha: color.a * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
  }

  void _paintInactiveOutline(
    Canvas canvas,
    Size size, [
    double progress = 1.0,
  ]) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final scale = 0.9 + 0.1 * eased;
    final center = size.center(Offset.zero);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-center.dx, -center.dy);
    if (type == QfSavedIconType.favorite) {
      canvas.drawPath(
        _heartPath(size),
        _strokePaint(inactiveColor, size.width * 0.09, eased),
      );
    } else {
      canvas.drawPath(
        _bookmarkPath(size),
        _strokePaint(inactiveColor, size.width * 0.09, eased),
      );
    }
    canvas.restore();
  }

  void _paintFavoriteActivation(Canvas canvas, Size size, double t) {
    final pop = math.sin(math.min(1.0, t / 0.65) * math.pi);
    final scale = 1.0 + pop * 0.28;
    final center = size.center(Offset.zero);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-center.dx, -center.dy);
    _paintHeart(canvas, size, _heartPath(size), activeColor, 1.0);
    canvas.restore();

    // Confetti berbentuk hati pink yang meledak dari tengah ke luar hati.
    if (t < 0.78) {
      final particleT = Curves.easeOutCubic.transform(
        (t / 0.78).clamp(0.0, 1.0),
      );
      final opacity = (1.0 - particleT).clamp(0.0, 1.0);
      final confetti = _heartPath(Size.square(size.width * 0.17));
      final confettiCenter = confetti.getBounds().center;
      for (var i = 0; i < 8; i++) {
        final angle = (math.pi * 2 / 8) * i - math.pi / 2;
        final distance = size.width * (0.48 + 0.28 * particleT);
        final offset = Offset(
          center.dx + math.cos(angle) * distance,
          center.dy + math.sin(angle) * distance,
        );
        canvas.save();
        canvas.translate(offset.dx, offset.dy);
        canvas.rotate(angle + particleT * math.pi * 1.5);
        canvas.translate(-confettiCenter.dx, -confettiCenter.dy);
        canvas.drawPath(
          confetti,
          _fillPaint(activeColor, opacity * (i.isEven ? 0.95 : 0.65)),
        );
        canvas.restore();
      }
    }
  }

  void _paintFavoriteDeactivation(Canvas canvas, Size size, double t) {
    final heart = _heartPath(size);

    // Fase 1: garis retakan zigzag berjalan dari atas ke bawah.
    const crackEnd = 0.35;
    if (t < crackEnd) {
      final drawProgress = (t / crackEnd).clamp(0.0, 1.0);
      _paintHeart(canvas, size, heart, activeColor, 1.0);

      canvas.save();
      canvas.clipPath(heart);
      canvas.drawPath(
        _crackLinePath(size, drawProgress),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.055
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.miter
          ..isAntiAlias = true,
      );
      canvas.restore();
      return;
    }

    // Fase 2: kedua belahan terpisah mengikuti garis retakan.
    // Fase 3: memudar dengan ease-in sebelum ikon idle (outline/hilang).
    final split = ((t - crackEnd) / 0.45).clamp(0.0, 1.0);
    final easedSplit = Curves.easeOutCubic.transform(split);
    final opacity = t < 0.8
        ? 1.0
        : (1.0 - Curves.easeIn.transform(((t - 0.8) / 0.2).clamp(0.0, 1.0)))
              .clamp(0.0, 1.0);
    final gap = size.width * 0.24 * easedSplit;
    final center = size.center(Offset.zero);

    // Sisa garis retakan sempat terlihat di celah, lalu ikut memudar.
    if (split < 0.5) {
      canvas.save();
      canvas.clipPath(heart);
      canvas.drawPath(
        _crackLinePath(size, 1.0),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.95 * (1.0 - split / 0.5))
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.05
          ..strokeJoin = StrokeJoin.miter
          ..isAntiAlias = true,
      );
      canvas.restore();
    }

    // Potongan dipindah sebagai satu kesatuan: transform dulu, baru clip,
    // supaya yang bergeser adalah belahan utuh — bukan bentuk terpotong ulang.
    canvas.save();
    canvas.translate(-gap, 0);
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.07 * easedSplit);
    canvas.translate(-center.dx, -center.dy);
    canvas.clipPath(_crackHalf(size, left: true));
    _paintHeart(canvas, size, heart, activeColor, opacity);
    canvas.restore();

    canvas.save();
    canvas.translate(gap, 0);
    canvas.translate(center.dx, center.dy);
    canvas.rotate(0.07 * easedSplit);
    canvas.translate(-center.dx, -center.dy);
    canvas.clipPath(_crackHalf(size, left: false));
    _paintHeart(canvas, size, heart, activeColor, opacity);
    canvas.restore();
  }

  /// Titik-titik garis retakan dari atas ke bawah hati.
  List<Offset> _crackPoints(Size size) {
    final w = size.width;
    final h = size.height;
    return [
      Offset(w * 0.5, h * 0.04),
      Offset(w * 0.44, h * 0.2),
      Offset(w * 0.56, h * 0.34),
      Offset(w * 0.45, h * 0.5),
      Offset(w * 0.55, h * 0.64),
      Offset(w * 0.47, h * 0.8),
      Offset(w * 0.52, h * 0.96),
    ];
  }

  /// Garis retakan yang tumbuh sesuai [progress] (0..1).
  Path _crackLinePath(Size size, double progress) {
    final points = _crackPoints(size);
    final scaled = progress * (points.length - 1);
    final whole = scaled.floor();
    final fraction = scaled - whole;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i <= whole && i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    if (whole < points.length - 1) {
      final next = Offset.lerp(points[whole], points[whole + 1], fraction)!;
      path.lineTo(next.dx, next.dy);
    }
    return path;
  }

  /// Setengah hati dengan tepi dalam mengikuti garis retakan zigzag.
  Path _crackHalf(Size size, {required bool left}) {
    final points = _crackPoints(size);
    final edge = left ? 0.0 : size.width;

    final path = Path()
      ..moveTo(edge, 0)
      ..lineTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    path
      ..lineTo(edge, size.height)
      ..close();
    return path;
  }

  void _paintBookmarkActivation(Canvas canvas, Size size, double t) {
    final path = _bookmarkPath(size);
    canvas.drawPath(path, _strokePaint(inactiveColor, size.width * 0.09));

    if (t < 1.0) {
      _paintWater(canvas, size, path, t);
    } else {
      canvas.drawPath(path, _fillPaint(activeColor));
    }
  }

  void _paintBookmarkDeactivation(Canvas canvas, Size size, double t) {
    final path = _bookmarkPath(size);
    final level = (1.0 - t).clamp(0.0, 1.0);
    // Fade halus di paruh akhir supaya ikon tidak hilang mendadak.
    final opacity = t < 0.6 ? 1.0 : (1.0 - ((t - 0.6) / 0.4)).clamp(0.0, 1.0);

    canvas.drawPath(
      path,
      _strokePaint(inactiveColor, size.width * 0.09, opacity),
    );
    if (level > 0.01) {
      _paintWater(canvas, size, path, level, opacity);
    }
  }

  void _paintWater(
    Canvas canvas,
    Size size,
    Path bookmark,
    double level, [
    double opacity = 1.0,
  ]) {
    final waterTop = size.height * (0.96 - 0.9 * level);
    final waveAmplitude = math.max(1.0, size.height * 0.035);
    final water = Path()..moveTo(0, waterTop);

    const steps = 12;
    for (var i = 1; i <= steps; i++) {
      final x = size.width * (i / steps);
      final y =
          waterTop +
          math.sin((i / steps) * math.pi * 4 + level * math.pi * 2) *
              waveAmplitude;
      water.lineTo(x, y);
    }
    water
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.save();
    canvas.clipPath(bookmark);
    canvas.drawPath(water, _fillPaint(activeColor, 0.9 * opacity));
    canvas.restore();
  }

  void _paintHeart(
    Canvas canvas,
    Size size,
    Path path,
    Color color,
    double opacity,
  ) {
    canvas.drawPath(path, _fillPaint(color, opacity));
  }

  Path _heartPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.5, h * 0.9)
      ..cubicTo(w * 0.06, h * 0.6, w * 0.02, h * 0.28, w * 0.24, h * 0.16)
      ..cubicTo(w * 0.36, h * 0.09, w * 0.47, h * 0.14, w * 0.5, h * 0.26)
      ..cubicTo(w * 0.53, h * 0.14, w * 0.64, h * 0.09, w * 0.76, h * 0.16)
      ..cubicTo(w * 0.98, h * 0.28, w * 0.94, h * 0.6, w * 0.5, h * 0.9)
      ..close();
  }

  Path _bookmarkPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.2, h * 0.06)
      ..lineTo(w * 0.8, h * 0.06)
      ..quadraticBezierTo(w * 0.9, h * 0.06, w * 0.9, h * 0.18)
      ..lineTo(w * 0.9, h * 0.94)
      ..lineTo(w * 0.5, h * 0.72)
      ..lineTo(w * 0.1, h * 0.94)
      ..lineTo(w * 0.1, h * 0.18)
      ..quadraticBezierTo(w * 0.1, h * 0.06, w * 0.2, h * 0.06)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _SavedIconPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.isActive != isActive ||
        oldDelegate.phase != phase ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.hideWhenInactive != hideWhenInactive;
  }
}
