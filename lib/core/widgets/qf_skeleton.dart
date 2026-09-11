import 'package:flutter/material.dart';

import '../design_system/spacing.dart';
import '../extensions/context_extension.dart';

/// Shimmer gradient wrapper dengan animasi sweeping horizontal yang halus
class QfShimmer extends StatefulWidget {
  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration duration;

  const QfShimmer({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1500),
  });

  @override
  State<QfShimmer> createState() => _QfShimmerState();
}

class _QfShimmerState extends State<QfShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    final base =
        widget.baseColor ?? (isDark ? colors.surface : colors.edgeSoft);
    final highlight =
        widget.highlightColor ??
        (isDark ? colors.edge : Colors.white.withValues(alpha: 0.85));

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: const Alignment(-2.0, -0.3),
              end: const Alignment(2.0, 0.3),
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [base, highlight, base],
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
      child: widget.child,
    );
  }
}

/// Primitive Skeleton Box
class QfSkeleton extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final ShapeBorder? shape;

  const QfSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = QurafySpacing.radiusMd,
    this.shape,
  });

  const QfSkeleton.circle({super.key, required double size})
    : width = size,
      height = size,
      borderRadius = 999,
      shape = const CircleBorder();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return Container(
      width: width,
      height: height,
      decoration: shape == null
          ? BoxDecoration(
              color: isDark ? colors.surface : colors.edgeSoft,
              borderRadius: BorderRadius.circular(borderRadius),
            )
          : ShapeDecoration(
              color: isDark ? colors.surface : colors.edgeSoft,
              shape: shape!,
            ),
    );
  }
}

/// Skeleton Tile untuk Surah List
class QfSurahTileSkeleton extends StatelessWidget {
  const QfSurahTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1)),
      ),
      child: const Row(
        children: [
          // Number Box
          QfSkeleton(width: 36, height: 36, borderRadius: 10),
          SizedBox(width: 16),

          // Title & Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: 120, height: 14),
                SizedBox(height: 6),
                QfSkeleton(width: 180, height: 11),
              ],
            ),
          ),

          // Arabic Name
          QfSkeleton(width: 60, height: 20),
        ],
      ),
    );
  }
}

/// Skeleton Card untuk Reader Verses
class QfVerseCardSkeleton extends StatelessWidget {
  const QfVerseCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Chip & Action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              QfSkeleton(width: 28, height: 24, borderRadius: 6),
              Row(
                children: [
                  QfSkeleton.circle(size: 24),
                  SizedBox(width: 12),
                  QfSkeleton.circle(size: 24),
                ],
              ),
            ],
          ),
          SizedBox(height: QurafySpacing.space4),

          // Arabic Multiline Block (Aligned Right)
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                QfSkeleton(width: double.infinity, height: 20),
                SizedBox(height: 8),
                QfSkeleton(width: 240, height: 20),
              ],
            ),
          ),
          SizedBox(height: QurafySpacing.space4),

          // Translation Multiline Block (Aligned Left)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              QfSkeleton(width: double.infinity, height: 13),
              SizedBox(height: 6),
              QfSkeleton(width: 200, height: 13),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton untuk Home Dashboard Screen
class QfHomeDashboardSkeleton extends StatelessWidget {
  const QfHomeDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Prayer Widget Skeleton Header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space4,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: QurafySpacing.space3),
                QfSkeleton(width: 160, height: 16),
                SizedBox(height: 8),
                QfSkeleton(width: 220, height: 24),
                SizedBox(height: QurafySpacing.space4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QfSkeleton(width: 50, height: 50, borderRadius: 12),
                    QfSkeleton(width: 50, height: 50, borderRadius: 12),
                    QfSkeleton(width: 50, height: 50, borderRadius: 12),
                    QfSkeleton(width: 50, height: 50, borderRadius: 12),
                    QfSkeleton(width: 50, height: 50, borderRadius: 12),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // QuickReadingCard Skeleton
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfSkeleton(width: 120, height: 20, borderRadius: 100),
                      SizedBox(height: QurafySpacing.space3),
                      QfSkeleton(width: 200, height: 24),
                      SizedBox(height: 8),
                      QfSkeleton(width: 140, height: 14),
                      SizedBox(height: QurafySpacing.space4),
                      QfSkeleton(
                        width: double.infinity,
                        height: 48,
                        borderRadius: 12,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // KhatamAnalyticsCard Skeleton
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          QfSkeleton(width: 32, height: 32, borderRadius: 8),
                          SizedBox(width: 12),
                          QfSkeleton(width: 140, height: 16),
                        ],
                      ),
                      SizedBox(height: QurafySpacing.space4),
                      QfSkeleton(width: 180, height: 26),
                      SizedBox(height: 8),
                      QfSkeleton(
                        width: double.infinity,
                        height: 6,
                        borderRadius: 100,
                      ),
                      SizedBox(height: QurafySpacing.space4),
                      Divider(),
                      SizedBox(height: QurafySpacing.space3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          QfSkeleton(width: 70, height: 30),
                          QfSkeleton(width: 70, height: 30),
                          QfSkeleton(width: 70, height: 30),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton untuk Khatam Plan Screen
class QfKhatamPlanSkeleton extends StatelessWidget {
  const QfKhatamPlanSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: QurafySpacing.space4),

          // 1. Progress Card Skeleton
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: 80, height: 12),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QfSkeleton(width: 100, height: 20),
                    QfSkeleton(width: 80, height: 14),
                  ],
                ),
                SizedBox(height: QurafySpacing.space2),
                QfSkeleton(
                  width: double.infinity,
                  height: 4,
                  borderRadius: 100,
                ),
                SizedBox(height: QurafySpacing.space3),
                Divider(),
                SizedBox(height: QurafySpacing.space2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QfSkeleton(width: 60, height: 28),
                    QfSkeleton(width: 60, height: 28),
                    QfSkeleton(width: 60, height: 28),
                    QfSkeleton(width: 60, height: 28),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 2. Spotlight Card Skeleton
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QfSkeleton(width: 60, height: 12),
                    QfSkeleton(width: 50, height: 16, borderRadius: 100),
                  ],
                ),
                SizedBox(height: QurafySpacing.space3),
                QfSkeleton(width: 220, height: 22),
                SizedBox(height: 6),
                QfSkeleton(width: 180, height: 14),
                SizedBox(height: 8),
                QfSkeleton(width: 120, height: 12),
                SizedBox(height: QurafySpacing.space4),
                QfSkeleton(
                  width: double.infinity,
                  height: 48,
                  borderRadius: 12,
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 3. Heatmap Skeleton
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QfSkeleton(width: 130, height: 12),
                    QfSkeleton(width: 80, height: 12),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: List.generate(
                    30,
                    (_) => const QfSkeleton(
                      width: 16,
                      height: 16,
                      borderRadius: 4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 4. Timeline Header & Items Skeleton
          const QfSkeleton(width: 140, height: 14),
          const SizedBox(height: 12),
          const QfSkeleton(
            width: double.infinity,
            height: 36,
            borderRadius: 10,
          ),
          const SizedBox(height: 12),
          ...List.generate(
            3,
            (_) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: const Row(
                children: [
                  QfSkeleton(width: 32, height: 32, borderRadius: 8),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfSkeleton(width: 160, height: 14),
                        SizedBox(height: 4),
                        QfSkeleton(width: 100, height: 11),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
        ],
      ),
    );
  }
}

/// Skeleton untuk Prayer Widget di Home Page
class QfPrayerWidgetSkeleton extends StatelessWidget {
  final bool showGreeting;

  const QfPrayerWidgetSkeleton({super.key, this.showGreeting = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header (Location & Countdown on left, Pill & Bell on right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QfSkeleton.circle(size: 16),
                  SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfSkeleton(width: 80, height: 14),
                      SizedBox(height: 4),
                      QfSkeleton(width: 130, height: 10),
                    ],
                  ),
                ],
              ),
              Row(
                children: const [
                  QfSkeleton(width: 80, height: 24, borderRadius: 100),
                  SizedBox(width: 8),
                  QfSkeleton.circle(size: 30),
                ],
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Prayer Times Strip Skeleton (5 items)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: List.generate(
                5,
                (index) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: const QfSkeleton(
                    width: 62,
                    height: 40,
                    borderRadius: 12,
                  ),
                ),
              ),
            ),
          ),

          if (showGreeting) ...[
            const SizedBox(height: QurafySpacing.space4),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: 180, height: 18),
                SizedBox(height: 4),
                QfSkeleton(width: 120, height: 12),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
