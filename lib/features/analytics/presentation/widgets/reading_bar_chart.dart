import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class DailyReadingPoint extends Equatable {
  final String dayLabel; // 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Aha'
  final int minutesRead;
  final bool isToday;
  final bool isTargetMet;

  const DailyReadingPoint({
    required this.dayLabel,
    required this.minutesRead,
    this.isToday = false,
    this.isTargetMet = false,
  });

  @override
  List<Object?> get props => [dayLabel, minutesRead, isToday, isTargetMet];
}

class ReadingBarChart extends StatefulWidget {
  final List<DailyReadingPoint> points;
  final int? maxMinutes;
  final int? targetMinutes;

  const ReadingBarChart({
    super.key,
    required this.points,
    this.maxMinutes,
    this.targetMinutes,
  });

  @override
  State<ReadingBarChart> createState() => _ReadingBarChartState();
}

class _ReadingBarChartState extends State<ReadingBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;

  // Interpolasi tinggi bar: nilai tampil = from + (to - from) * value.
  // Saat backdate, dari = nilai tampil sekarang, bukan nol — tidak ada flicker.
  List<double> _from = const [];
  List<double> _to = const [];
  bool _isFirstRun = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _to = _factorsOf(widget);
    _from = List<double>.filled(_to.length, 0.04);
    _controller.forward().whenComplete(() {
      if (mounted) _isFirstRun = false;
    });
  }

  @override
  void didUpdateWidget(covariant ReadingBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points == widget.points &&
        oldWidget.maxMinutes == widget.maxMinutes) {
      return;
    }
    final next = _factorsOf(widget);
    if (next == _to) return;

    // Ambil nilai tampil sekarang sebagai titik awal transisi.
    final t = _curved.value;
    _from = [
      for (var i = 0; i < _to.length; i++) _from[i] + (_to[i] - _from[i]) * t,
    ];
    // Samakan panjang bila jumlah titik berubah (jarang; selalu 7 hari).
    if (_from.length != next.length) {
      _from = List<double>.generate(
        next.length,
        (i) => i < _from.length ? _from[i] : 0.04,
      );
    }
    _to = next;
    _controller.forward(from: 0.0);
  }

  List<double> _factorsOf(ReadingBarChart w) {
    final highest = w.points.isEmpty
        ? 0
        : w.points.map((p) => p.minutesRead).reduce(math.max);
    final max = w.maxMinutes ?? (highest > 0 ? highest + 5 : 30);
    return [
      for (final p in w.points)
        p.minutesRead <= 0 ? 0.04 : (p.minutesRead / max).clamp(0.04, 1.0),
    ];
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

    final highestMinutes = widget.points.isEmpty
        ? 0
        : widget.points.map((p) => p.minutesRead).reduce(math.max);
    final effectiveMax =
        widget.maxMinutes ?? (highestMinutes > 0 ? highestMinutes + 5 : 30);
    final targetMinutes = widget.targetMinutes;
    final targetHeightFactor = targetMinutes != null && targetMinutes > 0
        ? (targetMinutes / effectiveMax).clamp(0.05, 1.0)
        : null;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AKTIVITAS MEMBACA MINGGU INI',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Menit / Hari',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          SizedBox(
            height: 18 + 4 + 100 + 8 + 16,
            child: AnimatedBuilder(
              animation: _curved,
              builder: (context, child) {
                final t = _curved.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: widget.points.map((point) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: Opacity(
                              opacity: _isFirstRun ? t : 1.0,
                              child: Center(
                                child: point.minutesRead > 0
                                    ? Text(
                                        '${point.minutesRead}m',
                                        style: typography.caption.copyWith(
                                          color: point.isToday
                                              ? colors.chart
                                              : colors.muted,
                                          fontSize: 10.0,
                                          fontWeight: point.isToday
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                        ),
                                      )
                                    : Text(
                                        '-',
                                        style: typography.caption.copyWith(
                                          color: colors.faint,
                                          fontSize: 10.0,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 4),

                    SizedBox(
                      height: 100,
                      child: Stack(
                        children: [
                          if (targetHeightFactor != null)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: targetHeightFactor * 100.0,
                              child: CustomPaint(
                                painter: _DashedLinePainter(
                                  color: colors.faint,
                                ),
                                child: const SizedBox(height: 1),
                              ),
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(widget.points.length, (i) {
                              final point = widget.points[i];
                              final from = i < _from.length ? _from[i] : 0.04;
                              final to = i < _to.length ? _to[i] : 0.04;
                              final heightFactor = (from + (to - from) * t)
                                  .clamp(0.04, 1.0);
                              final isCompleted = point.minutesRead > 0;
                              final meetsTarget = point.isTargetMet;

                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: isCompleted
                                          ? heightFactor
                                          : 0.04,
                                      child: Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: point.isToday
                                              ? colors.chart
                                              : isCompleted && meetsTarget
                                              ? colors.chart.withValues(
                                                  alpha: 0.55,
                                                )
                                              : isCompleted
                                              ? colors.chart.withValues(
                                                  alpha: 0.22,
                                                )
                                              : colors.edgeSoft,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    Row(
                      children: widget.points.map((point) {
                        return Expanded(
                          child: Center(
                            child: Text(
                              point.dayLabel,
                              style: typography.caption.copyWith(
                                color: point.isToday
                                    ? colors.chart
                                    : colors.muted,
                                fontWeight: point.isToday
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 11.0,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
          ),

          if (targetMinutes != null && targetMinutes > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: CustomPaint(
                    painter: _DashedLinePainter(color: colors.faint),
                    child: const SizedBox(height: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Target $targetMinutes mnt / hari',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  const _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;

    const dashWidth = 4.0;
    const dashGap = 3.0;
    double startX = 0.0;

    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset((startX + dashWidth).clamp(0.0, size.width), 0),
        paint,
      );
      startX += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
