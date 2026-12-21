import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import 'prayer_time_model.dart';

class DashboardHeader extends StatelessWidget {
  final PrayerType activeTime;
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

  /// `true` saat jadwal sholat belum tersedia: lokasi dan pill waktu memakai
  /// kerangka, sementara lonceng tetap aktif.
  final bool isLoading;

  const DashboardHeader({
    super.key,
    required this.activeTime,
    this.locationName,
    this.previewInfo,
    this.schedule,
    this.unreadCount = 0,
    this.collapsedGreeting,
    this.collapsedGreetingOpacity = 0.0,
    this.isLoading = false,
  });

  /// Reset status peringatan untuk keperluan testing.
  @visibleForTesting
  static void resetAlertState() {
    _NotificationBellButtonState.resetLastAlertedCount();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final isRamadan = RamadanThemeMarker.isActiveIn(context);

    if (isLoading) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: QfShimmer(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const QfSkeleton.circle(size: 16),
                  SizedBox(width: QurafySpacing.space3),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QfSkeleton(width: isRamadan ? 64 : 80, height: 12),
                        const SizedBox(height: 4),
                        QfSkeleton(width: isRamadan ? 88 : 120, height: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              QfShimmer(
                child: QfSkeleton(
                  width: isRamadan ? 68 : 80,
                  height: 24,
                  borderRadius: 100,
                ),
              ),
              const SizedBox(width: 8),
              _NotificationBellButton(
                unreadCount: unreadCount,
                isDark: isDark,
                onTap: () => context.push(AppRouter.notificationPath),
              ),
            ],
          ),
        ],
      );
    }

    final headerTextColor = isDark ? Colors.white : colors.body;
    final info = prayerDisplayData[activeTime]!;
    final formattedTime =
        schedule?.getFormattedTime(activeTime) ?? info.fallbackTime;

    return LayoutBuilder(
      builder: (context, constraints) {
        final pillMaxWidth = isRamadan && constraints.hasBoundedWidth
            ? math.min(184.0, (constraints.maxWidth - 110.0).clamp(72.0, 184.0))
            : 184.0;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: InkWell(
                borderRadius: BorderRadius.circular(8.0),
                onTap: () => context.push(AppRouter.qiblaPath),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1.0, left: 4.0),
                        child: Icon(
                          LucideIcons.compass,
                          size: 16.0,
                          color: headerTextColor,
                        ),
                      ),
                      SizedBox(width: QurafySpacing.space3),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              locationName ?? context.l10n.homeEnableLocation,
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
                                    color: headerTextColor.withValues(
                                      alpha: 0.85,
                                    ),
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
              ),
            ),
            const SizedBox(width: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: pillMaxWidth),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 6.0,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? colors.edgeSoft : colors.surface,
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(info.icon, size: 13.0, color: colors.accent),
                        const SizedBox(width: 5.0),
                        Flexible(
                          child: Text(
                            '${prayerLabel(context.l10n, activeTime)} $formattedTime',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.caption.copyWith(
                              color: colors.body,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                _NotificationBellButton(
                  unreadCount: unreadCount,
                  isDark: isDark,
                  onTap: () => context.push(AppRouter.notificationPath),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Tombol lonceng notifikasi dengan animasi goyang (shake) dan haptic saat data unread tiba.
class _NotificationBellButton extends StatefulWidget {
  final int unreadCount;
  final bool isDark;
  final VoidCallback onTap;

  const _NotificationBellButton({
    required this.unreadCount,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_NotificationBellButton> createState() =>
      _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<_NotificationBellButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _shakeAnimation;
  late final Animation<double> _badgeScaleAnimation;

  /// Melacak unreadCount terakhir yang sudah diperingatkan (animasi + haptic).
  /// Memastikan animasi hanya berputar SEKALI saat halaman pertama kali memuat data unread,
  /// dan tidak akan pernah bergetar lagi saat sliver di-scroll bolak-balik.
  static int? _lastAlertedCount;

  @visibleForTesting
  static void resetLastAlertedCount() {
    _lastAlertedCount = null;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    // Getar horizontal tajam (±7px) yang langsung terlihat jelas di layar
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -7.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -7.0, end: 7.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 7.0, end: -5.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -5.0, end: 5.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 5.0, end: -3.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -3.0, end: 3.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 3.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _badgeScaleAnimation = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    if (widget.unreadCount > 0 && _lastAlertedCount != widget.unreadCount) {
      _lastAlertedCount = widget.unreadCount;
      _triggerShakeAndHaptic();
    }
  }

  @override
  void didUpdateWidget(covariant _NotificationBellButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.unreadCount > 0 && _lastAlertedCount != widget.unreadCount) {
      _lastAlertedCount = widget.unreadCount;
      _triggerShakeAndHaptic();
    } else if (widget.unreadCount == 0) {
      _lastAlertedCount = 0;
    }
  }

  void _triggerShakeAndHaptic() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      if (!MediaQuery.disableAnimationsOf(context)) {
        _controller.forward(from: 0.0);
      }
    });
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

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_shakeAnimation.value, 0.0),
            child: child,
          );
        },
        child: Container(
          width: 38.0,
          height: 38.0,
          decoration: BoxDecoration(
            color: widget.isDark ? colors.edgeSoft : colors.surface,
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
                color: widget.isDark ? colors.ink : colors.body,
              ),
              if (widget.unreadCount > 0)
                Positioned(
                  top: -2.0,
                  right: -2.0,
                  child: AnimatedBuilder(
                    animation: _badgeScaleAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _controller.isAnimating
                            ? _badgeScaleAnimation.value
                            : 1.0,
                        alignment: Alignment.center,
                        child: child,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4.5),
                      constraints: const BoxConstraints(minWidth: 16.0),
                      height: 16.0,
                      decoration: BoxDecoration(
                        color: colors.danger,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: widget.isDark ? colors.paper : Colors.white,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.unreadCount > 99
                            ? '99+'
                            : '${widget.unreadCount}',
                        style: typography.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 9.0,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
