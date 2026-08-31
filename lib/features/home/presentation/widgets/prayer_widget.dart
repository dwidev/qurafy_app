import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import 'prayer_time_model.dart';
import 'dashboard_header.dart';
import 'prayer_times_strip.dart';
import 'dashboard_greeting.dart';

class StarsPainter extends CustomPainter {
  final List<Offset> offsets;
  final double maxHeight;

  const StarsPainter(this.offsets, {required this.maxHeight});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < offsets.length; i++) {
      final offset = offsets[i];
      if (offset.dy > maxHeight) continue;

      final x = offset.dx % size.width;
      final y = offset.dy % size.height;
      canvas.drawCircle(Offset(x, y), i % 2 == 0 ? 1.0 : 1.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant StarsPainter oldDelegate) => false;
}

class PrayerWidget extends StatefulWidget {
  final bool showGreeting;

  const PrayerWidget({super.key, this.showGreeting = true});

  @override
  State<PrayerWidget> createState() => _PrayerWidgetState();
}

class _PrayerWidgetState extends State<PrayerWidget> {
  PrayerTime? _previewPrayerTime;
  Timer? _revertTimer;

  final List<Offset> _starOffsets = const [
    Offset(40, 40),
    Offset(120, 60),
    Offset(80, 110),
    Offset(220, 50),
    Offset(180, 95),
    Offset(300, 70),
    Offset(260, 125),
    Offset(340, 115),
    Offset(60, 160),
    Offset(150, 150),
    Offset(280, 160),
    Offset(320, 45),
  ];

  @override
  void dispose() {
    _revertTimer?.cancel();
    super.dispose();
  }

  PrayerTime _getAutoPrayerTime() {
    final now = DateTime.now();
    final hour = now.hour;
    final minute = now.minute;
    final m = hour * 60 + minute;

    PrayerTime next;
    PrayerTime prev;
    int diff;

    if (m < 285) {
      next = PrayerTime.subuh;
      prev = PrayerTime.isya;
      diff = 285 - m;
    } else if (m < 720) {
      next = PrayerTime.dzuhur;
      prev = PrayerTime.subuh;
      diff = 720 - m;
    } else if (m < 915) {
      next = PrayerTime.ashar;
      prev = PrayerTime.dzuhur;
      diff = 915 - m;
    } else if (m < 1085) {
      next = PrayerTime.maghrib;
      prev = PrayerTime.ashar;
      diff = 1085 - m;
    } else if (m < 1155) {
      next = PrayerTime.isya;
      prev = PrayerTime.maghrib;
      diff = 1155 - m;
    } else {
      next = PrayerTime.subuh;
      prev = PrayerTime.isya;
      diff = (285 + 1440) - m;
    }

    if (diff <= 60) {
      return next;
    } else {
      return prev;
    }
  }

  PrayerTime get _activePrayerTime {
    return _previewPrayerTime ?? _getAutoPrayerTime();
  }

  void _onTimeSelected(PrayerTime time) {
    _revertTimer?.cancel();
    setState(() {
      _previewPrayerTime = time;
    });
    _revertTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _previewPrayerTime = null;
        });
      }
    });
  }

  String? get _previewInfo {
    if (_previewPrayerTime == null) return null;
    switch (_previewPrayerTime!) {
      case PrayerTime.subuh:
        return '7j 15m lagi menuju Dzuhur';
      case PrayerTime.dzuhur:
        return '3j 15m lagi menuju Ashar';
      case PrayerTime.ashar:
        return '2j 50m lagi menuju Maghrib';
      case PrayerTime.maghrib:
        return '1j 10m lagi menuju Isya';
      case PrayerTime.isya:
        return '9j 30m lagi menuju Subuh';
    }
  }

  Gradient _getGradient(PrayerTime time, Color endColor) {
    switch (time) {
      case PrayerTime.subuh:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF2B3A66), const Color(0xFFE8CFC0), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerTime.dzuhur:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF5EB3F5), const Color(0xFFEAF4FF), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerTime.ashar:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFDF0DD), endColor],
        );
      case PrayerTime.maghrib:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFBDCC7), const Color(0xFFF6C9D6), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerTime.isya:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF1E2340), endColor],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final active = _activePrayerTime;
    final isDarkBg = active == PrayerTime.subuh || active == PrayerTime.isya;
    final endColor = isDark ? colors.paper : const Color(0xFFFAFAFA);

    return AnimatedContainer(
      duration: QurafyTheme.motionBase,
      decoration: BoxDecoration(gradient: _getGradient(active, endColor)),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            if (isDarkBg)
              Positioned.fill(
                child: CustomPaint(
                  painter: StarsPainter(
                    _starOffsets,
                    maxHeight: active == PrayerTime.subuh ? 80.0 : 160.0,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(QurafySpacing.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DashboardHeader(
                    activeTime: active,
                    isDarkBg: isDarkBg,
                    previewInfo: _previewInfo,
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  PrayerTimesStrip(
                    active: active,
                    onTimeSelected: _onTimeSelected,
                  ),
                  if (widget.showGreeting) ...[
                    const SizedBox(height: QurafySpacing.space4),
                    DashboardGreeting(isDarkBg: isDarkBg),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
