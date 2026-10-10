import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import '../../../prayer_time/presentation/bloc/prayer_time_bloc.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_event.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_state.dart';
import 'dashboard_greeting.dart';
import 'dashboard_header.dart';
import 'prayer_time_model.dart';
import 'prayer_times_strip.dart';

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

class PrayerWidget extends StatelessWidget {
  final bool showGreeting;

  /// Jumlah pemberitahuan yang belum dibaca, untuk lencana lonceng.
  final int unreadCount;

  const PrayerWidget({
    super.key,
    this.showGreeting = true,
    this.unreadCount = 0,
  });

  static const List<Offset> _starOffsets = [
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

  Gradient _getGradient(PrayerType time, Color endColor) {
    switch (time) {
      case PrayerType.subuh:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF2B3A66), const Color(0xFFE8CFC0), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerType.terbit:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFE89A58), const Color(0xFFFBE4C8), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerType.dzuhur:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF5EB3F5), const Color(0xFFEAF4FF), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerType.ashar:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFDF0DD), endColor],
        );
      case PrayerType.maghrib:
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFBDCC7), const Color(0xFFF6C9D6), endColor],
          stops: const [0.0, 0.5, 1.0],
        );
      case PrayerType.isya:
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
    final endColor = isDark ? colors.paper : const Color(0xFFFAFAFA);

    return BlocBuilder<PrayerTimeBloc, PrayerTimeState>(
      builder: (context, state) {
        if (state is! PrayerTimeLoaded) {
          return Container(
            color: endColor,
            child: SafeArea(
              bottom: false,
              child: QfShimmer(
                child: QfPrayerWidgetSkeleton(showGreeting: showGreeting),
              ),
            ),
          );
        }

        final schedule = state.schedule;
        final active = state.activePrayer;
        final previewInfo = state.previewInfo;
        final locationName = schedule.locationName;
        final isDarkBg =
            active == PrayerType.subuh || active == PrayerType.isya;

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
                        maxHeight: active == PrayerType.subuh ? 80.0 : 160.0,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                    vertical: 14.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DashboardHeader(
                        activeTime: active,
                        isDarkBg: isDarkBg,
                        locationName: locationName,
                        previewInfo: previewInfo,
                        schedule: schedule,
                        unreadCount: unreadCount,
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      PrayerTimesStrip(
                        active: active,
                        schedule: schedule,
                        onTimeSelected: (time) {
                          context.read<PrayerTimeBloc>().add(
                            SelectPreviewPrayerEvent(time),
                          );
                        },
                      ),
                      if (showGreeting) ...[
                        const SizedBox(height: QurafySpacing.space3),
                        DashboardGreeting(isDarkBg: isDarkBg),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
