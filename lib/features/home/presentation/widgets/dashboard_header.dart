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

  /// Sapaan pengguna yang tampil di bawah lokasi saat app bar ter-scroll / menyusut.
  final String? collapsedGreeting;

  /// Opasitas sapaan mini saat transisi scroll.
  final double collapsedGreetingOpacity;

  const DashboardHeader({
    super.key,
    required this.activeTime,
    required this.isDarkBg,
    this.locationName,
    this.previewInfo,
    this.schedule,
    this.unreadCount = 0,
    this.collapsedGreeting,
    this.collapsedGreetingOpacity = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final headerTextColor = isDarkBg
        ? Colors.white
        : !isDark
        ? colors.body
        : colors.edge;
    final info = prayerDisplayData[activeTime]!;
    final formattedTime =
        schedule?.getFormattedTime(activeTime) ?? info.fallbackTime;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.0),
                child: Icon(
                  LucideIcons.mapPin,
                  size: 16.0,
                  color: headerTextColor,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      locationName ?? 'Jakarta, ID',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: headerTextColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.0,
                      ),
                    ),
                    if (collapsedGreeting != null &&
                        collapsedGreetingOpacity > 0.0) ...[
                      const SizedBox(height: 1),
                      Opacity(
                        opacity: collapsedGreetingOpacity,
                        child: Text(
                          collapsedGreeting!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: headerTextColor.withValues(alpha: 0.85),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ] else if (previewInfo != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        previewInfo!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.caption.copyWith(
                          color: headerTextColor.withValues(alpha: 0.8),
                          fontSize: 10.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 6.0,
              ),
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
                  Icon(info.icon, size: 13.0, color: colors.accent),
                  const SizedBox(width: 5),
                  Text(
                    '${info.label} $formattedTime',
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontWeight: FontWeight.bold,
                      fontSize: 11.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => context.push(AppRouter.notificationPath),
              child: Container(
                width: 38.0,
                height: 38.0,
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
                      size: 20.0,
                      color: isDark ? colors.ink : colors.body,
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: -2.0,
                        right: -2.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4.5),
                          constraints: const BoxConstraints(minWidth: 16.0),
                          height: 16.0,
                          decoration: BoxDecoration(
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: isDark ? colors.paper : Colors.white,
                              width: 1.5,
                            ),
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
