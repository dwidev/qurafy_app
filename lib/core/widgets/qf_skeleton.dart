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
