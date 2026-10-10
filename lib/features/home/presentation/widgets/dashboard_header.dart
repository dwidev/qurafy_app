import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import 'prayer_time_model.dart';

class DashboardHeader extends StatelessWidget {
  final PrayerType activeTime;
  final bool isDarkBg;
  final String? locationName;
  final String? previewInfo;
  final PrayerSchedule? schedule;

  /// Jumlah pemberitahuan yang belum dibaca. Nol berarti lencananya tidak
  /// digambar sama sekali — bukan digambar kosong.
  final int unreadCount;

  const DashboardHeader({
    super.key,
    required this.activeTime,
    required this.isDarkBg,
    this.locationName,
    this.previewInfo,
    this.schedule,
    this.unreadCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final headerTextColor = isDarkBg
        ? colors.ink
        : !isDark
        ? colors.body
        : colors.edge;
    final info = prayerDisplayData[activeTime]!;
    final formattedTime =
        schedule?.getFormattedTime(activeTime) ?? info.fallbackTime;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Icon(LucideIcons.mapPin, size: 16, color: headerTextColor),
            ),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locationName ?? 'Jakarta, ID',
                  style: typography.caption.copyWith(
                    color: headerTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (previewInfo != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    previewInfo!,
                    style: typography.caption.copyWith(
                      color: headerTextColor.withValues(alpha: 0.8),
                      fontSize: 10.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? colors.edgeSoft : const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(100),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(info.icon, size: 12, color: colors.accent),
                  const SizedBox(width: 4),
                  Text(
                    '${info.label} $formattedTime',
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontWeight: FontWeight.bold,
                      fontSize: 10.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => context.push(AppRouter.notificationPath),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDark ? colors.edgeSoft : const Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      LucideIcons.bell,
                      size: 15,
                      color: isDark ? colors.ink : colors.body,
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: -4,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          constraints: const BoxConstraints(minWidth: 15),
                          height: 15,
                          decoration: BoxDecoration(
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            unreadCount > 99 ? '99+' : '$unreadCount',
                            style: typography.caption.copyWith(
                              color: colors.paper,
                              fontWeight: FontWeight.bold,
                              fontSize: 9.0,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
