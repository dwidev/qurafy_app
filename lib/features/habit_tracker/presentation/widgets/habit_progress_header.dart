import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../domain/entities/habit.dart';

const List<String> _dayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Kartu target / fokus utama Habit Tracker menggunakan [QfPlanSurface]
/// dengan **circular progress ring** yang elegan di sisi kanan / kiri,
/// selaras dengan estetika spiritual modern Qurafy.
class HabitProgressHeader extends StatelessWidget {
  final List<Habit> habits;
  final DateTime date;

  const HabitProgressHeader({
    super.key,
    required this.habits,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final total = habits.length;
    final doneToday = habits.where((h) => h.isDoneOn(date)).length;
    final remaining = total - doneToday;
    final progress = total == 0 ? 0.0 : doneToday / total;

    final prayers = habits.where((h) => h.isPrayer).toList();
    final prayerDone = prayers.where((p) => p.isDoneOn(date)).length;
    final habitOnly = habits.where((h) => !h.isPrayer).toList();
    final habitDone = habitOnly.where((h) => h.isDoneOn(date)).length;

    var bestStreak = 0;
    for (final h in habits) {
      final s = h.streakAsOf(date);
      if (s > bestStreak) bestStreak = s;
    }

    final allDone = total > 0 && remaining == 0;

    return QfPlanSurface(
      radius: 20.0,
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Chip status hari ini & Tanggal
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.0,
                      height: 6.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: allDone ? colors.accent : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Text(
                      allDone
                          ? 'SEMUA SELESAI'
                          : 'HARI INI • $doneToday DARI $total',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 10.0,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${_dayNames[date.weekday - 1]}, ${date.day} ${_monthNames[date.month - 1]}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),

          // Baris 2: Teks Utama + Circular Progress Ring di samping
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Kolom Teks
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      allDone
                          ? 'Hari Penuh Berkah'
                          : '$doneToday dari $total selesai',
                      style: typo.fontVoice.copyWith(
                        fontSize: 21.0,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      allDone
                          ? 'Alhamdulillah, seluruh amalan tuntas.'
                          : 'Tersisa $remaining kebiasaan lagi hari ini.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.70),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14.0),

              // Progress Circle Khas
              _HabitProgressCircle(progress: progress, allDone: allDone),
            ],
          ),
          const SizedBox(height: 18.0),

          // Baris 3: Tiga metrik tenang tembus cahaya (Sholat / Habit / Streak)
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: 10.0,
              horizontal: 14.0,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DarkMetricItem(
                    label: 'Sholat fardhu',
                    value: '$prayerDone/${prayers.length}',
                  ),
                ),
                Container(
                  width: 1.0,
                  height: 22.0,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
                Expanded(
                  child: _DarkMetricItem(
                    label: 'Amalan harian',
                    value: '$habitDone/${habitOnly.length}',
                  ),
                ),
                Container(
                  width: 1.0,
                  height: 22.0,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
                Expanded(
                  child: _DarkMetricItem(
                    label: 'Runtunan terbaik',
                    value: bestStreak > 0 ? '$bestStreak hari' : '0',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lingkaran progress ring dengan busur gradient hijau yang tumbuh perlahan
/// setiap kali progres bertambah.
///
/// Nilai awal selalu `0` supaya halaman dibuka dalam keadaan kosong, lalu busur
/// mengisi dari keadaan sekarang menuju progres terbaru — tidak pernah mulai
/// dari penuh lalu menyusut. Angka persentase ikut berjalan bersama busur.
class _HabitProgressCircle extends StatefulWidget {
  final double progress;
  final bool allDone;

  const _HabitProgressCircle({required this.progress, required this.allDone});

  @override
  State<_HabitProgressCircle> createState() => _HabitProgressCircleState();
}

class _HabitProgressCircleState extends State<_HabitProgressCircle> {
  /// Nilai yang sedang tampil; titik awal animasi berikutnya.
  double _value = 0.0;

  @override
  void didUpdateWidget(_HabitProgressCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.progress.clamp(0.0, 1.0);
    if (next == _value) return;
    _value = next;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final target = widget.progress.clamp(0.0, 1.0);

    return SizedBox(
      width: 64.0,
      height: 64.0,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: _value, end: target),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeOutCubic,
        onEnd: () => _value = target,
        builder: (context, value, _) {
          final percent = (value * 100).round();
          final done = widget.allDone && value >= 0.999;
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(64.0, 64.0),
                painter: _RingPainter(
                  progress: value,
                  accentColor: colors.accent,
                  trackColor: Colors.white.withValues(alpha: 0.12),
                  isDark: context.theme.brightness == Brightness.dark,
                ),
              ),
              if (done)
                Icon(
                  LucideIcons.check,
                  size: 22.0,
                  color: context.theme.brightness == Brightness.dark
                      ? const Color(0xFF86EFAC)
                      : const Color(0xFF22C55E),
                )
              else
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color trackColor;
  final bool isDark;

  const _RingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = 5.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Track background
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    // Busur gradient hijau mengikuti sapuan busur: pangkal hijau cerah, ujung
    // hijau tua — palet sama dengan progress bar & heatmap aplikasi sehingga
    // "selesai" terlihat konsisten di seluruh app.
    final arcRect = Rect.fromCircle(center: center, radius: radius);
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: 2 * math.pi,
        colors: isDark
            ? const [Color(0xFF86EFAC), Color(0xFF22C55E), Color(0xFF86EFAC)]
            : const [Color(0xFF22C55E), Color(0xFF15803D), Color(0xFF22C55E)],
        stops: const [0.0, 0.75, 1.0],
        transform: GradientRotation(startAngle),
      ).createShader(arcRect);

    canvas.drawArc(arcRect, startAngle, sweepAngle, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isDark != isDark;
  }
}

class _DarkMetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _DarkMetricItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.0,
            color: Colors.white.withValues(alpha: 0.55),
            fontWeight: FontWeight.w400,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
