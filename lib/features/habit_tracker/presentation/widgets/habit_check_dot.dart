import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

/// Gradient hijau bersama untuk semua penanda "selesai" di Habit Tracker.
LinearGradient habitDoneGradient(Brightness brightness) {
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

/// Centang melingkar bergradasi hijau — satu-satunya bahasa visual "selesai"
/// di Habit Tracker.
///
/// Satu definisi dipakai oleh kartu sholat dan baris kebiasaan supaya status
/// selesai selalu tampil identik. Saat belum selesai bentuknya outline tipis;
/// saat selesai gradasi hijau mengisi bulatan tanpa border tambahan.
///
/// `progress` (0..1) mengisi bulatan sedikit demi sedikit mengikuti progres
/// harian; default `0` berarti kosong sampai pengguna mencentangnya. Status
/// selesai ditentukan oleh [done], bukan oleh [progress].
///
/// Dengan [animate], animasi penyelesaian hanya dipicu saat status berubah
/// menjadi selesai — bukan saat widget dibangun ulang atau dibuat ulang (mis.
/// baris dipindah karena pin), sehingga centang yang sudah terisi tetap diam.
class HabitCheckDot extends StatefulWidget {
  final bool done;
  final double size;
  final double progress;
  final bool animate;

  const HabitCheckDot({
    super.key,
    required this.done,
    this.size = 20.0,
    this.progress = 0.0,
    this.animate = false,
  });

  @override
  State<HabitCheckDot> createState() => _HabitCheckDotState();
}

class _HabitCheckDotState extends State<HabitCheckDot> {
  /// Nilai yang ditampilkan saat widget pertama dibangun — titik awal animasi
  /// berikutnya.
  ///
  /// Dimulai dari status saat ini supaya centang yang sudah selesai langsung
  /// tampil penuh tanpa animasi ulang ketika barisnya dibangun ulang (mis.
  /// dipindah karena pin). Animasi tetap berjalan saat status berubah lewat
  /// [didUpdateWidget].
  late double _value;

  @override
  void initState() {
    super.initState();
    _value = _target;
  }

  /// Nilai yang seharusnya ditampilkan sekarang.
  ///
  /// Belum selesai → hanya busur progres harian (habit bertarget), dan habit
  /// biasa tanpa progres selalu `0`. Selesai → penuh `1`.
  double get _target => widget.done ? 1.0 : widget.progress.clamp(0.0, 1.0);

  @override
  void didUpdateWidget(HabitCheckDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Hanya perubahan status hari ini yang menggeser nilai — rebuild karena
    // alasan lain (mis. kartu sholat lain di-toggle) tidak mengubah apa pun,
    // sehingga centang yang sudah terisi tetap diam di tempatnya.
    final next = _target;
    if (next == _value) return;
    _value = next;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final brightness = context.theme.brightness;

    final target = _target;
    final duration = widget.animate
        ? const Duration(milliseconds: 900)
        : const Duration(milliseconds: 180);

    return TweenAnimationBuilder<double>(
      // `begin` = nilai yang sedang tampil, `end` = target baru. Nilai awal
      // mengikuti status saat mount sehingga centang yang sudah selesai tidak
      // beranimasi ulang saat barisnya dibuat ulang.
      tween: Tween<double>(begin: _value, end: target),
      duration: duration,
      curve: widget.animate ? Curves.easeOutCubic : Curves.easeOut,
      // Setelah animasi selesai, simpan nilai akhir sebagai titik awal berikut.
      onEnd: () => _value = target,
      builder: (context, value, _) {
        final size = widget.size;
        // Terisi penuh hanya ketika target penuh DAN animasi sudah mencapai
        // akhir — mencegah kilasan centang hijau sebelum animasi berjalan.
        final full = target >= 1.0 && value >= 1.0;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: full ? habitDoneGradient(brightness) : null,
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
