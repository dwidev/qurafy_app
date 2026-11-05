import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_skeleton.dart';

/// Skeleton daftar "Riwayat grup" — menggantikan spinner penuh saat ringkasan
/// riwayat pertama kali dimuat.
class GroupHistoryListSkeleton extends StatelessWidget {
  const GroupHistoryListSkeleton({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfShimmer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space2,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        itemCount: rows,
        separatorBuilder: (_, _) =>
            const SizedBox(height: QurafySpacing.space3),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(QurafySpacing.space4),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
            border: Border.all(color: colors.edgeSoft, width: 1.0),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  QfSkeleton.circle(size: 30),
                  SizedBox(width: 12),
                  QfSkeleton(width: 70, height: 16, borderRadius: 6),
                  Spacer(),
                  QfSkeleton(width: 56, height: 18, borderRadius: 999),
                ],
              ),
              SizedBox(height: QurafySpacing.space3),
              QfSkeleton(width: 160, height: 16),
              SizedBox(height: 8),
              QfSkeleton(width: 200, height: 12),
              SizedBox(height: QurafySpacing.space4),
              QfSkeleton(width: 90, height: 12),
              SizedBox(height: 6),
              QfSkeleton(width: double.infinity, height: 5, borderRadius: 999),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton "Detail riwayat grup" — menggantikan spinner penuh saat detail satu
/// grup lampau dimuat.
class GroupHistoryDetailSkeleton extends StatelessWidget {
  const GroupHistoryDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfShimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space3,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        children: [
          const QfSkeleton(width: 180, height: 26),
          const SizedBox(height: 10),
          const QfSkeleton(width: 120, height: 14),
          const SizedBox(height: QurafySpacing.space5),
          Container(
            height: 120,
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
              border: Border.all(color: colors.edgeSoft, width: 1.0),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: 140, height: 16),
                SizedBox(height: QurafySpacing.space3),
                QfSkeleton(
                  width: double.infinity,
                  height: 10,
                  borderRadius: 999,
                ),
                SizedBox(height: 10),
                QfSkeleton(width: 80, height: 12),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          const QfSkeleton(width: 110, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          const Wrap(
            spacing: QurafySpacing.space3,
            runSpacing: QurafySpacing.space3,
            children: [
              QfSkeleton(width: 72, height: 28, borderRadius: 999),
              QfSkeleton(width: 72, height: 28, borderRadius: 999),
              QfSkeleton(width: 72, height: 28, borderRadius: 999),
            ],
          ),
        ],
      ),
    );
  }
}
