import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_skeleton.dart';

/// Kerangka (skeleton) halaman Rincian anggota (relay member analytics) —
/// ditampilkan menggantikan spinner penuh saat data pertama kali dimuat.
///
/// Meniru struktur [_MemberAnalyticsBody] (avatar + nama → tiga stat → daftar
/// bacaan) supaya transisi ke konten terasa mulus.
class GroupMemberAnalyticsSkeleton extends StatelessWidget {
  const GroupMemberAnalyticsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space2,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        children: [
          // Kepala: avatar + nama + subjudul.
          const Row(
            children: [
              QfSkeleton.circle(size: 48),
              SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    QfSkeleton(width: 150, height: 20),
                    SizedBox(height: 6),
                    QfSkeleton(width: 180, height: 12),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // Tiga stat ringkas.
          const Row(
            children: [
              Expanded(child: _StatSkeleton()),
              Expanded(child: _StatSkeleton()),
              Expanded(child: _StatSkeleton()),
            ],
          ),

          const SizedBox(height: QurafySpacing.space5),

          // Seksi bacaan.
          const QfSkeleton(width: 70, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          ...List.generate(
            3,
            (_) => Container(
              margin: const EdgeInsets.only(bottom: QurafySpacing.space2),
              padding: const EdgeInsets.all(QurafySpacing.space3),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QfSkeleton(width: 22, height: 22, borderRadius: 6),
                  SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfSkeleton(width: double.infinity, height: 13),
                        SizedBox(height: 6),
                        QfSkeleton(width: 140, height: 11),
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

class _StatSkeleton extends StatelessWidget {
  const _StatSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QfSkeleton(width: 16, height: 16, borderRadius: 5),
        SizedBox(height: 6),
        QfSkeleton(width: 40, height: 20),
        SizedBox(height: 4),
        QfSkeleton(width: 56, height: 11),
      ],
    );
  }
}
