import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import 'prayer_time_model.dart';

class PrayerTimesStrip extends StatelessWidget {
  final PrayerType active;
  final ValueChanged<PrayerType> onTimeSelected;
  final PrayerSchedule? schedule;

  const PrayerTimesStrip({
    super.key,
    required this.active,
    required this.onTimeSelected,
    this.schedule,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: mainDailyPrayers.map((time) {
          final info = prayerDisplayData[time]!;
          final timeText =
              schedule?.getFormattedTime(time) ?? info.fallbackTime;
          final isActive = active == time;

          final bg = isActive
              ? (isDark ? Colors.white : Colors.black)
              : colors.surface;
          final textColor = isActive
              ? (isDark ? Colors.black : Colors.white)
              : colors.body;
          final subtitleColor = isActive
              ? (isDark ? Colors.black54 : Colors.white.withValues(alpha: 0.7))
              : colors.muted;
          final border = isActive
              ? BorderSide.none
              : BorderSide(color: colors.edgeSoft, width: 1);

          return GestureDetector(
            onTap: () => onTimeSelected(time),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
                border: border != BorderSide.none
                    ? Border.fromBorderSide(border)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 1,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    info.label,
                    style: typography.caption.copyWith(
                      color: subtitleColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    timeText,
                    style: typography.body.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
