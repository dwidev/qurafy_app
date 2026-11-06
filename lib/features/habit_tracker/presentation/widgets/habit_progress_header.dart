import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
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

/// Fokal point halaman: ring progres di kanan, kalimat sisa amalan di kiri,
/// lalu grid tiga metrik pendukung di kaki kartu.
///
/// Ring dipakai karena satu-satunya angka yang perlu ditangkap sekilas adalah
/// persentase hari ini. Metrik lain disusun sebagai grid label-nilai tanpa
/// kotak tambahan, supaya tetap terbaca sebagai satu kartu, bukan kartu di
/// dalam kartu.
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
      final s = h.streak ?? h.streakAsOf(date);
      if (s > bestStreak) bestStreak = s;
    }

    final allDone = total > 0 && remaining == 0;

    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_dayNames[date.weekday - 1]}, ${date.day} ${_monthNames[date.month - 1]}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                ),
              ),
              if (bestStreak > 0)
                Text(
                  '$bestStreak hari beruntun',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: colors.muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14.0),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      allDone
                          ? 'Hari ini tuntas'
                          : '$doneToday dari $total selesai',
                      style: typo.heading.copyWith(
                        fontSize: 22.0,
                        fontWeight: FontWeight.w500,
                        color: colors.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      allDone
                          ? 'Semua amalan hari ini sudah ditandai.'
                          : '$remaining amalan lagi untuk hari ini.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14.0),
              _HabitProgressCircle(progress: progress, allDone: allDone),
            ],
          ),
          const SizedBox(height: 16.0),

          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          const SizedBox(height: 12.0),

          _StatCard(
            children: [
              Expanded(
                child: _StatCell(
                  label: 'Sholat fardu',
                  value: '$prayerDone/${prayers.length}',
                ),
              ),
              _StatDivider(),
              Expanded(
                child: _StatCell(
                  label: 'Kebiasaan',
                  value: '$habitDone/${habitOnly.length}',
                ),
              ),
              _StatDivider(),
              Expanded(
                child: _StatCell(
                  label: 'Konsistensi',
                  value: bestStreak > 0 ? '$bestStreak hari' : '0',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu kartu kaca lembut untuk seluruh meta hari ini: blur tipis, isi
/// transparan, dan pemisah halus di antara tiga metrik.
class _StatCard extends StatelessWidget {
  final List<Widget> children;

  const _StatCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 500.0, sigmaY: 1.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          decoration: BoxDecoration(
            color: colors.edgeSoft.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: colors.edgeSoft, width: 1.0),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Satu metrik di dalam kartu: label kecil di atas, nilai di bawah.
class _StatCell extends StatelessWidget {
  final String label;
  final String value;

  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w400,
            color: colors.muted,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3.0),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: colors.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Pemisah tipis antar metrik di dalam kartu yang sama.
class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      child: Container(width: 1.0, height: 26.0, color: colors.edge),
    );
  }
}

/// Lingkaran progress dengan busur hijau yang tumbuh saat progres bertambah.
///
/// Nilai awal selalu `0` supaya busur mengisi dari keadaan sekarang, bukan
/// mulai penuh lalu menyusut saat halaman dibuka.
class _HabitProgressCircle extends StatefulWidget {
  final double progress;
  final bool allDone;

  const _HabitProgressCircle({required this.progress, required this.allDone});

  @override
  State<_HabitProgressCircle> createState() => _HabitProgressCircleState();
}

class _HabitProgressCircleState extends State<_HabitProgressCircle> {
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
                  trackColor: colors.edge,
                  isDark: context.theme.brightness == Brightness.dark,
                  themeColors: colors,
                ),
              ),
              if (done)
                Icon(LucideIcons.check, size: 22.0, color: colors.accent)
              else
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: colors.ink,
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
  final QurafyColors themeColors;

  const _RingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.isDark,
    required this.themeColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = 5.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    final arcRect = Rect.fromCircle(center: center, radius: radius);
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: 2 * math.pi,
        colors: isDark
            ? [themeColors.accent, themeColors.chart, themeColors.accent]
            : [themeColors.chart, themeColors.accentDeep, themeColors.chart],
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
        oldDelegate.isDark != isDark ||
        oldDelegate.themeColors != themeColors;
  }
}
