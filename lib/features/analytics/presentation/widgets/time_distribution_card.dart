import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';

import 'prayer_time_card.dart';
import '../../domain/entities/analytics_speed_insight.dart';

/// Kartu waktu tilawah **personal**: kecepatan, waktu favorit, dan sebaran
/// bacaan menurut waktu salat.
///
/// Bentuknya kini sepenuhnya milik [PrayerTimeCard] bersama — kartu grup
/// memakai widget yang sama, sehingga sebaran waktu salat tampil dengan satu
/// desain di seluruh app.
class TimeDistributionCard extends StatelessWidget {
  final double averageMinutesPerPage;
  final String primeTimeWindow;
  final TimeDistribution timeDistribution;

  const TimeDistributionCard({
    super.key,
    required this.averageMinutesPerPage,
    required this.primeTimeWindow,
    required this.timeDistribution,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasSpeed = averageMinutesPerPage > 0;
    final hasPrimeTime =
        primeTimeWindow.trim().isNotEmpty && primeTimeWindow.trim() != '-';

    return PrayerTimeCard(
      // Ketujuh waktu salat selalu tampil, termasuk yang 0% — sebaran nol juga
      // fakta ("belum pernah membaca di Dhuha"), dan bentuk kartu jadi tetap
      // antar periode sehingga perbandingan antar waktu terbaca tanpa baris
      // yang tiba-tiba hilang.
      buckets: [
        PrayerTimeBucket(
          label: l10n.analyticsPrayerSubuh,
          percent: timeDistribution.subuh,
        ),
        PrayerTimeBucket(
          label: l10n.analyticsPrayerDhuha,
          percent: timeDistribution.dhuha,
        ),
        PrayerTimeBucket(
          label: l10n.analyticsPrayerDzuhur,
          percent: timeDistribution.dzuhur,
        ),
        PrayerTimeBucket(
          label: l10n.analyticsPrayerAshar,
          percent: timeDistribution.ashar,
        ),
        PrayerTimeBucket(
          label: l10n.analyticsPrayerMaghrib,
          percent: timeDistribution.maghrib,
        ),
        PrayerTimeBucket(
          label: l10n.analyticsPrayerIsya,
          percent: timeDistribution.isya,
        ),
        PrayerTimeBucket(
          label: l10n.analyticsPrayerNight,
          percent: timeDistribution.night,
        ),
      ],
      stats: [
        PrayerTimeStat(
          label: l10n.analyticsReadingSpeed,
          value: hasSpeed
              ? l10n.analyticsMinutesPerPage(
                  _trimDecimal(averageMinutesPerPage),
                )
              : '-',
        ),
        PrayerTimeStat(
          label: l10n.analyticsFavoriteTime,
          value: hasPrimeTime ? primeTimeWindow : '-',
        ),
      ],
    );
  }

  /// `3.0` → `3`, `2.4` → `2.4`. Angka bulat tidak perlu desimal palsu.
  static String _trimDecimal(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}
