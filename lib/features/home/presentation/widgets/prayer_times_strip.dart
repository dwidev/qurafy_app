import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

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

          // Tombol aktif memakai gradasi elegant: gelap khas Qurafy di mode
          // terang, putih lembut di mode gelap — keduanya kontras dengan
          // gradient langit di belakangnya.
          final Gradient? activeGradient = isActive
              ? (isDark
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.white, QurafyColors.light.edge],
                      )
                    : kQfDarkGradient)
              : null;
          final textColor = isActive
              ? (isDark ? Colors.black : Colors.white)
              : colors.body;
          final subtitleColor = isActive
              ? (isDark ? Colors.black54 : Colors.white.withValues(alpha: 0.7))
              : colors.muted;

          return Padding(
            padding: const EdgeInsets.only(right: QurafySpacing.space2),
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  color: isActive ? null : colors.surface,
                  gradient: activeGradient,
                  borderRadius: BorderRadius.circular(12),
                  border: isActive
                      ? null
                      : Border.all(color: colors.edgeSoft, width: 1),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 1,
                            offset: const Offset(0, 1),
                          ),
                        ],
                ),
                child: InkWell(
                  onTap: () => onTimeSelected(time),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space3,
                      vertical: 3,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          prayerLabel(context.l10n, time),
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
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
