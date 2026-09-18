import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class DailyReadingPoint {
  final String dayLabel; // 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Aha'
  final int minutesRead;
  final int versesRead;
  final bool isToday;

  const DailyReadingPoint({
    required this.dayLabel,
    required this.minutesRead,
    required this.versesRead,
    this.isToday = false,
  });
}

class ReadingBarChart extends StatefulWidget {
  final List<DailyReadingPoint> points;
  final int? maxMinutes;

  const ReadingBarChart({super.key, required this.points, this.maxMinutes});

  @override
  State<ReadingBarChart> createState() => _ReadingBarChartState();
}

class _ReadingBarChartState extends State<ReadingBarChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _curvedAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _curvedAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _animationController.forward();
  }

  @override
  void didUpdateWidget(covariant ReadingBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _animationController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Hitung max dinamis dari data tertinggi minggu ini + buffer 5 menit
    final highestMinutes = widget.points.isEmpty
        ? 0
        : widget.points.map((p) => p.minutesRead).reduce(math.max);
    final effectiveMax =
        widget.maxMinutes ?? (highestMinutes > 0 ? highestMinutes + 5 : 30);

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1),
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

          // Bar chart representation
          SizedBox(
            height: 140,
            child: AnimatedBuilder(
              animation: _curvedAnimation,
              builder: (context, child) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: widget.points.map((point) {
                    final targetHeightFactor =
                        (point.minutesRead / effectiveMax).clamp(0.05, 1.0);
                    final animatedHeightFactor =
                        targetHeightFactor * _curvedAnimation.value;
                    final isCompleted = point.minutesRead > 0;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Opacity(
                              opacity: _curvedAnimation.value,
                              child: point.minutesRead > 0
                                  ? Text(
                                      '${point.minutesRead}m',
                                      style: typography.caption.copyWith(
                                        color: point.isToday
                                            ? colors.accent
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
                            const SizedBox(height: 4),

                            // Bar
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: isCompleted
                                      ? animatedHeightFactor.clamp(0.04, 1.0)
                                      : 0.04,
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: point.isToday
                                          ? colors.accent
                                          : isCompleted
                                          ? colors.body.withValues(alpha: 0.85)
                                          : colors.edgeSoft,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Day label
                            Text(
                              point.dayLabel,
                              style: typography.caption.copyWith(
                                color: point.isToday
                                    ? colors.ink
                                    : colors.muted,
                                fontWeight: point.isToday
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 11.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
