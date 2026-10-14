import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_skeleton.dart';

/// Kerangka (skeleton) halaman Analitik grup — ditampilkan menggantikan spinner
/// penuh saat data pertama kali dimuat.
///
/// Meniru struktur [_AnalyticsBody] secara longgar (judul grup → ringkasan →
/// grafik → sebaran → aktivitas → kalender → daftar anggota) supaya transisi ke
/// konten terasa mulus.
class GroupAnalyticsSkeleton extends StatelessWidget {
  const GroupAnalyticsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget card({required List<Widget> children}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );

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
          // Kepala: nama grup + chips meta.
          const QfSkeleton(width: 180, height: 22),
          const SizedBox(height: QurafySpacing.space3),
          const Row(
            children: [
              QfSkeleton(width: 72, height: 22, borderRadius: 100),
              SizedBox(width: QurafySpacing.space2),
              QfSkeleton(width: 64, height: 22, borderRadius: 100),
              SizedBox(width: QurafySpacing.space2),
              QfSkeleton(width: 80, height: 22, borderRadius: 100),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // Ringkasan.
          card(
            children: const [
              QfSkeleton(width: 120, height: 12),
              SizedBox(height: QurafySpacing.space2),
              QfSkeleton(width: double.infinity, height: 16),
              SizedBox(height: 6),
              QfSkeleton(width: 200, height: 16),
              SizedBox(height: QurafySpacing.space3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  QfSkeleton(width: 64, height: 28),
                  QfSkeleton(width: 64, height: 28),
                  QfSkeleton(width: 64, height: 28),
                ],
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space5),

          // Grafik kemajuan.
          const QfSkeleton(width: 140, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          SizedBox(
            height: 180,
            child: card(
              children: const [
                QfSkeleton(width: 100, height: 12),
                Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    QfSkeleton(width: 22, height: 50),
                    QfSkeleton(width: 22, height: 80),
                    QfSkeleton(width: 22, height: 38),
                    QfSkeleton(width: 22, height: 70),
                    QfSkeleton(width: 22, height: 100),
                    QfSkeleton(width: 22, height: 44),
                    QfSkeleton(width: 22, height: 88),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: QurafySpacing.space5),

          // Sebaran porsi.
          const QfSkeleton(width: 110, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          card(
            children: const [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  QfSkeleton(width: 60, height: 12),
                  QfSkeleton(width: 40, height: 12),
                ],
              ),
              SizedBox(height: QurafySpacing.space3),
              QfSkeleton(width: double.infinity, height: 10, borderRadius: 6),
              SizedBox(height: QurafySpacing.space2),
              QfSkeleton(width: double.infinity, height: 10, borderRadius: 6),
              SizedBox(height: QurafySpacing.space2),
              QfSkeleton(width: double.infinity, height: 10, borderRadius: 6),
            ],
          ),

          const SizedBox(height: QurafySpacing.space5),

          // Aktivitas mingguan.
          const QfSkeleton(width: 130, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          card(
            children: const [
              QfSkeleton(width: 80, height: 12),
              SizedBox(height: QurafySpacing.space3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  QfSkeleton(width: 18, height: 40),
                  QfSkeleton(width: 18, height: 64),
                  QfSkeleton(width: 18, height: 30),
                  QfSkeleton(width: 18, height: 52),
                  QfSkeleton(width: 18, height: 70),
                  QfSkeleton(width: 18, height: 44),
                  QfSkeleton(width: 18, height: 58),
                ],
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space5),

          // Kalender konsistensi.
          const QfSkeleton(width: 120, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          card(
            children: [
              const QfSkeleton(width: double.infinity, height: 14),
              const SizedBox(height: QurafySpacing.space3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 7; i++)
                    const QfSkeleton(width: 22, height: 22, borderRadius: 6),
                ],
              ),
              const SizedBox(height: QurafySpacing.space3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 7; i++)
                    const QfSkeleton(width: 22, height: 22, borderRadius: 6),
                ],
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space5),

          // Daftar anggota.
          const QfSkeleton(width: 80, height: 14),
          const SizedBox(height: QurafySpacing.space3),
          ...List.generate(
            3,
            (_) => Container(
              margin: const EdgeInsets.only(bottom: QurafySpacing.space2),
              padding: const EdgeInsets.all(QurafySpacing.space3),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: const Row(
                children: [
                  QfSkeleton.circle(size: 36),
                  SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfSkeleton(width: 130, height: 14),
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
