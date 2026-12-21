import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_ornaments.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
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
    // Penting: pakai `brightness` (target tema), BUKAN token warna yang
    // dianimasikan. Saat tema diganti, `MaterialApp`/`AnimatedTheme` meng-
    // *lerp* warna tema selama ~200ms sementara `brightness` langsung berubah.
    // Kalau endColor diambil dari `context.colors.paper` yang sedang ter-lerp,
    // frame-frame awal transisi memberi abu-abu (~#848484) — dan header bisa
    // "berhenti" di situ, membuat patahan di batas bawah header. Dengan memilih
    // token target sesuai brightness, header langsung memakai warna final.
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final badgeTotal =
        unreadCount ??
        context.select<NotificationBadgeBloc, int>((bloc) => bloc.state.total);

    return SliverPersistentHeader(
      key: ValueKey<(bool, bool)>((isDarkMode, isRamadan)),
      pinned: true,
      delegate: HomePrayerHeaderDelegate(
        statusBarHeight: statusBarHeight,
        showGreeting: showGreeting,
        unreadCount: badgeTotal,
        isDarkMode: isDarkMode,
        isRamadan: isRamadan,
      ),
    );
  }
}

/// Delegate untuk header sliver animasi di dashboard Home.
class HomePrayerHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double statusBarHeight;
  final bool showGreeting;
  final int unreadCount;

  /// Mode gelap saat delegate dibuat. Dipakai murni sebagai pemicu rebuild,
  /// bukan sebagai sumber warna — warnanya tetap dibaca dari `context` di
  /// [build] supaya token yang dipakai selalu yang terbaru.
  final bool isDarkMode;

  /// Status aktif penanda tema Ramadan agar ornamen tajuk langsung tampil atau
  /// hilang saat pratinjau diubah tanpa perlu menggulir.
  final bool isRamadan;

  const HomePrayerHeaderDelegate({
    required this.statusBarHeight,
    required this.isDarkMode,
    this.isRamadan = false,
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
        oldDelegate.unreadCount != unreadCount ||
        oldDelegate.isDarkMode != isDarkMode ||
        oldDelegate.isRamadan != isRamadan;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    // Sama seperti di [HomePrayerSliverAppBar]: ambil warna halaman target dari
    // brightness, bukan `colors.paper` yang sedang dianimasikan. Lihat catatan
    // di sana soal patahan akibat token yang ter-lerp.
    final endColor = isDark
        ? PrayerVisuals.darkPageColor
        : PrayerVisuals.lightPageColor;

    return BlocBuilder<PrayerTimeBloc, PrayerTimeState>(
      builder: (context, state) {
        if (state is! PrayerTimeLoaded) {
          final collapseDelta = (maxExtent - minExtent).clamp(
            1.0,
            double.infinity,
          );
          final progress = (shrinkOffset / collapseDelta).clamp(0.0, 1.0);
          final greetingOpacity = (1.0 - progress * 2.2).clamp(0.0, 1.0);
          final stripOpacity = (1.0 - progress * 1.8).clamp(0.0, 1.0);
          final headerTop =
              statusBarHeight +
              lerpDouble(12.0, (kToolbarHeight - 38.0) / 2, progress)!;

          return SizedBox.expand(
            child: ClipRect(
              child: Container(
                color: endColor,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (isRamadan &&
                        (showGreeting ? greetingOpacity : stripOpacity) > 0.0)
                      Positioned(
                        top: showGreeting
                            ? statusBarHeight + 106.0
                            : statusBarHeight,
                        right: QurafySpacing.space3,
                        child: Opacity(
                          opacity: showGreeting
                              ? greetingOpacity
                              : stripOpacity,
                          child: RamadanLanternCluster(
                            width: showGreeting ? 108.0 : 84.0,
                            height: showGreeting ? 82.0 : 60.0,
                            opacity: showGreeting ? 0.92 : 0.72,
                            onDarkBackdrop: isDark,
                          ),
                        ),
                      ),
                    if (showGreeting && greetingOpacity > 0.0)
                      Positioned(
                        top: statusBarHeight + 118.0,
                        left: QurafySpacing.space4,
                        right: QurafySpacing.space4,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: greetingOpacity,
                            child: DashboardGreeting(onDarkBackground: isDark),
                          ),
                        ),
                      ),
                    if (stripOpacity > 0.0)
                      Positioned(
                        top: statusBarHeight + 62.0,
                        left: QurafySpacing.space4,
                        right: QurafySpacing.space4,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: stripOpacity,
                            child: QfShimmer(
                              child: const QfPrayerTimesStripSkeleton(),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: headerTop,
                      left: QurafySpacing.space4,
                      right: isRamadan
                          ? RamadanTheme.topOrnamentActionsRightPadding
                          : QurafySpacing.space4,
                      child: DashboardHeader(
                        activeTime: PrayerType.dzuhur,
                        isLoading: true,
                        unreadCount: unreadCount,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final schedule = state.schedule;
        final active = state.activePrayer;
        final previewInfo = state.localizedPreviewInfo(context.l10n);
        final locationName = schedule.locationName;
        final isDarkBg =
            active == PrayerType.subuh || active == PrayerType.isya;
        // Sapaan mengikuti kecerahan latar di posisinya, bukan sekadar preset:
        // di mode gelap Ashar/Maghrib/Isya gradasinya berakhir gelap sehingga
        // teks gelap tenggelam.
        final greetingOnDark = PrayerVisuals.greetingOnDarkBackdrop(
          active,
          endColor,
        );

        final collapseDelta = (maxExtent - minExtent).clamp(
          1.0,
          double.infinity,
        );
        final progress = (shrinkOffset / collapseDelta).clamp(0.0, 1.0);

        String? userName;
        var isNameLoading = false;
        try {
          final authState = context.watch<AuthBloc>().state;
          if (authState is Authenticated) {
            userName = authState.user.name.split(' ')[0];
          } else if (authState is AuthInitial || authState is AuthLoading) {
            isNameLoading = true;
          }
        } catch (_) {
          userName = null;
          isNameLoading = true;
        }
        final greetingName = (userName != null && userName.isNotEmpty)
            ? userName
            : context.l10n.homeGreetingFriend;
        final collapsedGreeting = showGreeting
            ? context.l10n.homeGreetingWithName(
                isNameLoading ? '…' : greetingName,
              )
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
                gradient: PrayerVisuals.getGradient(active, endColor),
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
                            PrayerVisuals.starOffsets,
                            maxHeight: active == PrayerType.subuh
                                ? 80.0
                                : 160.0,
                          ),
                        ),
                      ),
                    ),

                  if (isRamadan &&
                      (showGreeting ? greetingOpacity : stripOpacity) > 0.0)
                    Positioned(
                      top: showGreeting
                          ? statusBarHeight + 106.0
                          : statusBarHeight,
                      right: QurafySpacing.space3,
                      child: Opacity(
                        opacity: showGreeting ? greetingOpacity : stripOpacity,
                        child: Transform.translate(
                          offset: showGreeting ? greetingOffset : stripOffset,
                          child: RamadanLanternCluster(
                            width: showGreeting ? 108.0 : 84.0,
                            height: showGreeting ? 82.0 : 60.0,
                            opacity: showGreeting ? 0.92 : 0.72,
                            onDarkBackdrop: showGreeting
                                ? greetingOnDark
                                : (isDarkBg || isDark),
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
                            child: DashboardGreeting(
                              onDarkBackground: greetingOnDark,
                              isNameLoading: isNameLoading,
                            ),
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
                    right: isRamadan
                        ? RamadanTheme.topOrnamentActionsRightPadding
                        : QurafySpacing.space4,
                    child: DashboardHeader(
                      key: const ValueKey('dashboard_header'),
                      activeTime: active,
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

/// Palet suasana waktu salat (fajar, terbit, siang, sore, senja, malam).
///
/// Nilai hex di sini adalah warna atmosfer yang disengaja (§11 design-system),
/// bukan token yang terlupa. Diangkat ke konstanta bernama agar tidak menjadi
/// magic number di dalam fungsi gradient.
abstract final class PrayerAtmosphereColors {
  static const Color subuh = Color(0xFF8E7B9E); // lavender fajar
  static const Color terbit = Color(0xFFE89A58); // jingga matahari terbit
  static const Color dzuhur = Color(0xFF6FA8D8); // biru langit
  static const Color ashar = Color(0xFFE2C39B); // pasir sore
  static const Color maghrib = Color(0xFFE8B7C8); // merah jambu senja
  static const Color isya = Color(0xFF1E2340); // navy malam
}

abstract final class PrayerVisuals {
  static const Color lightPageColor = Color(0xFFFAFAFA);
  static const Color darkPageColor = Color(0xFF0A0A0A);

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
    final (colors, stops) = _gradientStops(time, endColor);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
      stops: stops,
    );
  }

  static const double greetingFraction = 0.6;

  static bool greetingOnDarkBackdrop(PrayerType time, Color endColor) {
    final stops = _gradientStops(time, endColor);
    final sampled = _sampleStops(stops.$1, stops.$2, greetingFraction);
    return sampled.computeLuminance() < 0.4;
  }

  /// Warna tanda tiap preset (bagian atas gradient). Dipakai untuk membangun
  /// gradient yang **kontinu terhadap [endColor]** — lihat [_gradientStops].
  static Color _signature(PrayerType time) {
    switch (time) {
      case PrayerType.subuh:
        return PrayerAtmosphereColors.subuh;
      case PrayerType.terbit:
        return PrayerAtmosphereColors.terbit;
      case PrayerType.dzuhur:
        return PrayerAtmosphereColors.dzuhur;
      case PrayerType.ashar:
        return PrayerAtmosphereColors.ashar;
      case PrayerType.maghrib:
        return PrayerAtmosphereColors.maghrib;
      case PrayerType.isya:
        return PrayerAtmosphereColors.isya;
    }
  }

  static (List<Color>, List<double>) _gradientStops(
    PrayerType time,
    Color endColor,
  ) {
    final signature = _signature(time);
    const weights = <double>[0.0, 0.34, 0.62, 0.82, 1.0];
    final stops = <double>[0.0, 0.28, 0.55, 0.78, 1.0];
    final colors = [
      for (final w in weights) Color.lerp(signature, endColor, w)!,
    ];
    return (colors, stops);
  }

  static Color _sampleStops(List<Color> colors, List<double> stops, double t) {
    final clamped = t.clamp(stops.first, stops.last);
    for (var i = 0; i < stops.length - 1; i++) {
      final lo = stops[i];
      final hi = stops[i + 1];
      if (clamped <= hi) {
        final span = hi - lo;
        final local = span <= 0 ? 0.0 : (clamped - lo) / span;
        return Color.lerp(colors[i], colors[i + 1], local)!;
      }
    }
    return colors.last;
  }
}
