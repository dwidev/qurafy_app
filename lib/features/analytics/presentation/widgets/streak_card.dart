import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../widgets/analytics_section_card.dart';

/// Dua angka streak (saat ini & terpanjang) dalam satu kartu ramping.
///
/// Sengaja tidak lagi memakai label kapital ber-tracking lebar: halaman ini
/// mengikuti tata bahasa arsip khatam, di mana label selalu huruf biasa
/// berukuran kecil (`muted`) dan nilai selalu `ink`. Streak juga turun jadi
/// grid metrik biasa — dua angka, satu pembagi — bukan dua blok visual besar,
/// supaya kartu ini tidak berebut perhatian dengan angka utama.
class StreakCard extends StatelessWidget {
  final int currentStreak;
  final int longestStreak;

  const StreakCard({
    super.key,
    required this.currentStreak,
    required this.longestStreak,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return AnalyticsSectionCard(
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsMetricGrid(
            metrics: [
              AnalyticsMetric(
                label: l10n.analyticsStreakCurrent,
                value: l10n.analyticsDaysValue(currentStreak),
              ),
              AnalyticsMetric(
                label: l10n.analyticsStreakLongest,
                value: l10n.analyticsDaysValue(longestStreak),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          Text(
            l10n.analyticsStreakHint,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
