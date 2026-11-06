import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../extensions/context_extension.dart';

/// Gradient hijau bersama untuk semua penanda "selesai" di Habit Tracker.
LinearGradient qfHabitDoneGradient(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final colors = isDark ? QurafyColors.dark : QurafyColors.light;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: isDark
        ? [colors.accent, colors.chart]
        : [colors.accent, colors.accentDeep],
  );
}

/// Tombol centang melingkar bergradasi hijau — satu-satunya bahasa visual
/// "selesai" untuk habit di Habit Tracker, kalender Journey, dan aksi cepat
/// Home.
///
/// Satu widget memegang seluruh animasi: nilai progres hidup di `State` ini,
/// bukan di pemanggil. Mencentang menggerakkan progres maju ke penuh;
/// membatalkan menggerakkannya mundur ke [progress] (default kosong). Tidak ada
/// pemanggil yang perlu menyimpan atau menghitung nilai animasi.
///
/// [onPressed] menjadikan bulatan sebuah tombol. Selama animasi berjalan tombol
/// mengunci dirinya, jadi ketukan beruntun tidak mengirim aksi ganda.
///
/// Status selesai ditentukan oleh [done], bukan oleh [progress]. [progress]
/// (0..1) hanya mengisi busur tipis untuk habit bertarget.
class QfHabitCheckDot extends StatefulWidget {
  final bool done;
  final double size;
  final double progress;
  final bool animate;

  /// Aksi centang/batal. `null` membuat bulatan murni indikator visual.
  final VoidCallback? onPressed;

  const QfHabitCheckDot({
    super.key,
    required this.done,
    this.size = 20.0,
    this.progress = 0.0,
    this.animate = false,
    this.onPressed,
  });

  @override
  State<QfHabitCheckDot> createState() => _QfHabitCheckDotState();
}

class _QfHabitCheckDotState extends State<QfHabitCheckDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// Target animasi terakhir; dibandingkan dengan target baru saat rebuild.
  late double _destination;

  /// `true` sejak diketuk sampai animasinya selesai — penjaga klik beruntun.
  bool _locked = false;

  double get _target => widget.done ? 1.0 : widget.progress.clamp(0.0, 1.0);

  Duration get _duration => widget.animate
      ? const Duration(milliseconds: 900)
      : const Duration(milliseconds: 180);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
    _destination = _target;
    // Mulai dari status saat ini supaya centang yang sudah selesai langsung
    // tampil penuh tanpa animasi ulang saat halaman dibuka.
    _controller.value = _destination;
    _controller.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      _locked = false;
    }
  }

  @override
  void didUpdateWidget(covariant QfHabitCheckDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _target;
    if (target != _destination) {
      _destination = target;
      _controller.animateTo(
        target,
        duration: _duration,
        curve: widget.animate ? Curves.easeOutCubic : Curves.easeOut,
      );
    } else if (_locked && !_controller.isAnimating) {
      // Aksi tidak mengubah status (mis. request gagal): lepas kunci.
      _locked = false;
    }
  }

  void _handleTap() {
    if (widget.onPressed == null || _locked || _controller.isAnimating) return;
    _locked = true;
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final brightness = context.theme.brightness;

    final dot = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final size = widget.size;
        final value = _controller.value;
        // Terisi penuh hanya ketika target penuh DAN animasi sudah mencapai
        // akhir — mencegah kilasan centang hijau sebelum animasi berjalan.
        final full = _destination >= 1.0 && value >= 1.0;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: full ? qfHabitDoneGradient(brightness) : null,
            border: full ? null : Border.all(color: colors.edge, width: 1.5),
          ),
          child: full
              ? Icon(
                  LucideIcons.check,
                  size: size * 0.56,
                  color: colors.onAccent,
                )
              : CustomPaint(
                  // Kosong total saat value 0: painter tidak menggambar apa pun,
                  // jadi bulatan hanya berupa outline tipis berongga.
                  painter: _DotProgressPainter(
                    value: value,
                    color: colors.edge,
                    accentColor: colors.accent,
                  ),
                ),
        );
      },
    );

    if (widget.onPressed == null) return dot;

    return Semantics(
      button: true,
      checked: widget.done,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: dot,
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }
}

/// Bulatan progres tipis: busur hijau tumbuh dari atas searah jarum jam.
class _DotProgressPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color accentColor;

  _DotProgressPainter({
    required this.value,
    required this.color,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Tidak ada busur sama sekali saat kosong: bulatan benar-benar bersih,
    // hanya menyisakan outline tipis dari dekorasi di luar painter.
    if (value <= 0.0) return;
    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = accentColor;
    canvas.drawArc(rect, -1.5708, 6.2832 * value, false, paint);
  }

  @override
  bool shouldRepaint(_DotProgressPainter old) =>
      old.value != value || old.color != color;
}
