import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_skeleton.dart';

/// Kerangka Habit Tracker saat data pertama kali dimuat.
///
/// Susunannya mengikuti halaman aslinya: kartu ringkasan gelap, lima kartu
/// sholat, lalu daftar habit. Dengan begitu layar tidak melompat saat data
/// masuk, dan perpindahan ke spinner tunggal tidak perlu.
class HabitTrackerSkeleton extends StatelessWidget {
  const HabitTrackerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space2,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: const [
        _HeroSkeleton(),
        SizedBox(height: QurafySpacing.space6),
        _PrayerSkeleton(),
        SizedBox(height: QurafySpacing.space6),
        _HabitListSkeleton(),
      ],
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 16.0),
      child: const QfShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                QfSkeleton(width: 118, height: 10),
                Spacer(),
                QfSkeleton(width: 66, height: 10),
              ],
            ),
            SizedBox(height: 16.0),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfSkeleton(width: 172, height: 20),
                      SizedBox(height: 8.0),
                      QfSkeleton(width: 132, height: 10),
                    ],
                  ),
                ),
                SizedBox(width: 14.0),
                QfSkeleton.circle(size: 62),
              ],
            ),
            SizedBox(height: 18.0),
            QfSkeleton(width: double.infinity, height: 1),
            SizedBox(height: 14.0),
            Row(
              children: [
                Expanded(child: _StatSkeleton()),
                Expanded(child: _StatSkeleton()),
                Expanded(child: _StatSkeleton()),
              ],
            ),
          ],
        ),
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
        QfSkeleton(width: 38, height: 9),
        SizedBox(height: 6.0),
        QfSkeleton(width: 54, height: 12),
      ],
    );
  }
}

class _PrayerSkeleton extends StatelessWidget {
  const _PrayerSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              children: [
                QfSkeleton(width: 92, height: 13),
                Spacer(),
                QfSkeleton(width: 44, height: 11),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            children: [
              for (var i = 0; i < 5; i++) ...[
                if (i > 0) const SizedBox(width: 6.0),
                Expanded(
                  child: Container(
                    height: 78.0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 10.0,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(14.0),
                      border: Border.all(color: colors.edgeSoft, width: 1),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QfSkeleton.circle(size: 18),
                        Spacer(),
                        QfSkeleton(width: 34, height: 9),
                        SizedBox(height: 5.0),
                        QfSkeleton(width: 24, height: 7),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _HabitListSkeleton extends StatelessWidget {
  const _HabitListSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              QfSkeleton(width: 108, height: 13),
              Spacer(),
              QfSkeleton(width: 36, height: 11),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          QfSurfaceCard(
            radius: 18.0,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1.0,
                      thickness: 1.0,
                      color: colors.edgeSoft,
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 16.0,
                    ),
                    child: Row(
                      children: [
                        QfSkeleton.circle(size: 20),
                        SizedBox(width: 14.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              QfSkeleton(width: 148, height: 12),
                              SizedBox(height: 7.0),
                              QfSkeleton(width: 104, height: 9),
                            ],
                          ),
                        ),
                        SizedBox(width: 12.0),
                        QfSkeleton.circle(size: 22),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
