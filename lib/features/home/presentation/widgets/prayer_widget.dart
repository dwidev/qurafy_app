import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../notification/presentation/bloc/notification_badge_bloc.dart';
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

/// Animated SliverAppBar untuk dashboard Home.
///
/// Menggunakan [SliverPersistentHeader] dengan `pinned: true` yang menyusut
/// saat halaman di-scroll:
/// - Saat expanded (di puncak): menampilkan header lokasi, strip jadwal sholat,
///   dan sapaan pengguna dengan gradient langit waktu sholat.
/// - Saat collapsed (terpin di atas): strip jadwal sholat dan sapaan memudar
///   halus, menyisakan app bar tetap yang ramping berisi lokasi, pill jadwal
///   sholat aktif, dan tombol lonceng notifikasi.
class HomePrayerSliverAppBar extends StatelessWidget {
  final bool showGreeting;

  /// Jumlah pemberitahuan belum dibaca. Bila `null`, dibaca otomatis dari
  /// [NotificationBadgeBloc].
  final int? unreadCount;

  const HomePrayerSliverAppBar({
    super.key,
    this.showGreeting = true,
    this.unreadCount,
  });

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;
    final badgeTotal =
        unreadCount ??
        context.select<NotificationBadgeBloc, int>((bloc) => bloc.state.total);

    return SliverPersistentHeader(
      pinned: true,
      delegate: HomePrayerHeaderDelegate(
        statusBarHeight: statusBarHeight,
        showGreeting: showGreeting,
        unreadCount: badgeTotal,
      ),
    );
  }
}

/// Delegate untuk header sliver animasi di dashboard Home.
class HomePrayerHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double statusBarHeight;
  final bool showGreeting;
  final int unreadCount;

  const HomePrayerHeaderDelegate({
    required this.statusBarHeight,
    this.showGreeting = true,
    this.unreadCount = 0,
  });

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => statusBarHeight + (showGreeting ? 196.0 : 130.0);

  @override
  bool shouldRebuild(covariant HomePrayerHeaderDelegate oldDelegate) {
    return oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.showGreeting != showGreeting ||
        oldDelegate.unreadCount != unreadCount;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final endColor = isDark ? colors.paper : const Color(0xFFFAFAFA);

    return BlocBuilder<PrayerTimeBloc, PrayerTimeState>(
      builder: (context, state) {
        if (state is! PrayerTimeLoaded) {
          return SizedBox.expand(
            child: Container(
              color: endColor,
              child: SafeArea(
                bottom: false,
                child: QfShimmer(
                  child: QfPrayerWidgetSkeleton(showGreeting: showGreeting),
                ),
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

        final collapseDelta = (maxExtent - minExtent).clamp(
          1.0,
          double.infinity,
        );
        final progress = (shrinkOffset / collapseDelta).clamp(0.0, 1.0);

        String? userName;
        try {
          final authState = context.watch<AuthBloc>().state;
          if (authState is Authenticated) {
            userName = authState.user.name.split(' ')[0];
          }
        } catch (_) {
          userName = null;
        }
        final greetingName = (userName != null && userName.isNotEmpty)
            ? userName
            : 'Sahabat';
        final collapsedGreeting = showGreeting
            ? 'Assalamu\'alaikum, $greetingName'
            : null;
        final collapsedGreetingOpacity = ((progress - 0.25) / 0.45).clamp(
          0.0,
          1.0,
        );

        final greetingOpacity = (1.0 - progress * 2.2).clamp(0.0, 1.0);
        final greetingOffset = Offset(0, -20.0 * progress);

        final stripOpacity = (1.0 - progress * 1.8).clamp(0.0, 1.0);
        final stripOffset = Offset(0, -10.0 * progress);

        final headerTop =
            statusBarHeight +
            lerpDouble(12.0, (kToolbarHeight - 38.0) / 2, progress)!;

        return SizedBox.expand(
          child: ClipRect(
            child: Container(
              decoration: BoxDecoration(
                gradient: PrayerWidget.getGradient(active, endColor),
                border: progress > 0.05
                    ? Border(
                        bottom: BorderSide(
                          color: colors.edgeSoft.withValues(alpha: progress),
                          width: 1.0,
                        ),
                      )
                    : null,
                boxShadow: progress > 0.05
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: 0.04 * progress,
                          ),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (isDarkBg)
                    Positioned.fill(
                      child: Opacity(
                        opacity: (1.0 - progress * 1.5).clamp(0.0, 1.0),
                        child: CustomPaint(
                          painter: StarsPainter(
                            PrayerWidget.starOffsets,
                            maxHeight: active == PrayerType.subuh
                                ? 80.0
                                : 160.0,
                          ),
                        ),
                      ),
                    ),

                  // Greeting (hanya bila showGreeting dan masih terlihat)
                  if (showGreeting && greetingOpacity > 0.0)
                    Positioned(
                      top: statusBarHeight + 118.0,
                      left: QurafySpacing.space4,
                      right: QurafySpacing.space4,
                      child: IgnorePointer(
                        ignoring: greetingOpacity < 0.8,
                        child: Opacity(
                          opacity: greetingOpacity,
                          child: Transform.translate(
                            offset: greetingOffset,
                            child: DashboardGreeting(isDarkBg: isDarkBg),
                          ),
                        ),
                      ),
                    ),

                  // Strip Jadwal Sholat
                  if (stripOpacity > 0.0)
                    Positioned(
                      top: statusBarHeight + 62.0,
                      left: QurafySpacing.space4,
                      right: QurafySpacing.space4,
                      child: IgnorePointer(
                        ignoring: stripOpacity < 0.8,
                        child: Opacity(
                          opacity: stripOpacity,
                          child: Transform.translate(
                            offset: stripOffset,
                            child: PrayerTimesStrip(
                              active: active,
                              schedule: schedule,
                              onTimeSelected: (time) {
                                context.read<PrayerTimeBloc>().add(
                                  SelectPreviewPrayerEvent(time),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Header Bar (Lokasi, Pill Sholat, Bell Notifikasi) — selalu ada di atas
                  Positioned(
                    key: const ValueKey('dashboard_header_bar'),
                    top: headerTop,
                    left: QurafySpacing.space4,
                    right: QurafySpacing.space4,
                    child: DashboardHeader(
                      key: const ValueKey('dashboard_header'),
                      activeTime: active,
                      isDarkBg: isDarkBg,
                      locationName: locationName,
                      previewInfo: progress > 0.25 ? null : previewInfo,
                      schedule: schedule,
                      unreadCount: unreadCount,
                      collapsedGreeting: collapsedGreeting,
                      collapsedGreetingOpacity: collapsedGreetingOpacity,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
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

  static const List<Offset> starOffsets = [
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

  static Gradient getGradient(PrayerType time, Color endColor) {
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
          decoration: BoxDecoration(gradient: getGradient(active, endColor)),
          child: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                if (isDarkBg)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: StarsPainter(
                        starOffsets,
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
