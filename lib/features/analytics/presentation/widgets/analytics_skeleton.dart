import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_skeleton.dart';

class AnalyticsSkeleton extends StatelessWidget {
  const AnalyticsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Hero Card Skeleton
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QfSkeleton(width: 140, height: 12),
                    QfSkeleton(width: 50, height: 18, borderRadius: 6),
                  ],
                ),
                const SizedBox(height: 14),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    QfSkeleton(width: 70, height: 32),
                    SizedBox(width: 8),
                    QfSkeleton(width: 30, height: 16),
                  ],
                ),
                const SizedBox(height: 6),
                const QfSkeleton(width: 180, height: 12),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      QfSkeleton(width: 60, height: 28),
                      QfSkeleton(width: 60, height: 28),
                      QfSkeleton(width: 60, height: 28),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),

          // 2. Main Middle Card Skeleton (Chart or Calendar)
          Container(
            height: 180,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: 120, height: 14),
                Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    QfSkeleton(width: 24, height: 60),
                    QfSkeleton(width: 24, height: 90),
                    QfSkeleton(width: 24, height: 40),
                    QfSkeleton(width: 24, height: 80),
                    QfSkeleton(width: 24, height: 110),
                    QfSkeleton(width: 24, height: 50),
                    QfSkeleton(width: 24, height: 95),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),

          // 3. Insight Card Skeleton
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfSkeleton(width: 70, height: 12),
                      SizedBox(height: 6),
                      QfSkeleton(width: 100, height: 20),
                    ],
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfSkeleton(width: 70, height: 12),
                      SizedBox(height: 6),
                      QfSkeleton(width: 120, height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // 4. Tiles Skeleton
          const QfSkeleton(width: 110, height: 12),
          const SizedBox(height: 10),
          ...List.generate(
            3,
            (_) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  QfSkeleton(width: 36, height: 36, borderRadius: 8),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfSkeleton(width: 140, height: 14),
                        SizedBox(height: 4),
                        QfSkeleton(width: 90, height: 11),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
