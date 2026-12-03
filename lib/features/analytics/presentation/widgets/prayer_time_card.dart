import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import 'analytics_section_card.dart';

/// Satu ember waktu salat pada [PrayerTimeCard].
///
/// [percent] 0–100, sudah dihitung pemanggil dari sumbernya masing-masing —
/// personal mengirim persen dari server, grup mengirim detik lalu
/// membaginya sendiri. Widget ini tak perlu tahu asalnya.
class PrayerTimeBucket {
  const PrayerTimeBucket({required this.label, required this.percent});

  final String label;
  final int percent;
}

/// Sebutan singkat satu ember waktu di kepala kartu (mis. "Waktu utama").
class PrayerTimeStat {
  const PrayerTimeStat({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;
}

/// Kartu **waktu tilawah** — dipakai bersama oleh Analitik personal dan
/// Analitik grup.
///
/// Satu bentuk untuk satu data: sebelumnya personal dan grup punya kartu
/// masing-masing dengan tata letak berbeda untuk sebaran waktu salat yang
/// sama, sehingga pengguna melihat dua desain untuk satu konsep.
///
/// Susunan kartu dari atas ke bawah:
///  1. [heading] + [subtitle] (opsional), dipisah garis rambut;
///  2. satu atau dua [stats] ringkas di grid metrik (opsional);
///  3. deretan ember [buckets], masing-masing satu baris label + persen dan
///     bilah penuh selebar kartu.
///
/// Peringkat ditandai **hanya** lewat ketebalan huruf pada ember tertinggi —
/// teks lain tetap `ink` penuh supaya terbaca, dan bilah non-teratas dipudarkan
/// tanpa mengganti warna. Satu hue, beda intensitas.
class PrayerTimeCard extends StatelessWidget {
  const PrayerTimeCard({
    super.key,
    required this.buckets,
    this.heading,
    this.subtitle,
    this.stats = const [],
    this.emptyMessage,
  });

  /// Ember waktu salat, urut tampil (mis. Subuh → Malam).
  final List<PrayerTimeBucket> buckets;

  /// Judul kartu. Kosongkan bila judulnya sudah dipasang di luar kartu.
  final String? heading;

  /// Keterangan di bawah judul. `null` menyembunyikannya.
  final String? subtitle;

  /// Angka ringkas di atas sebaran (mis. "Waktu utama" / "Durasi baca").
  final List<PrayerTimeStat> stats;

  /// Pesan saat **seluruh** ember bernilai 0. Bila `null`, kartu menampilkan
  /// ember 0% seperti biasa.
  final String? emptyMessage;

  /// `true` bila seluruh ember bernilai 0.
  bool get _isAllZero => buckets.every((b) => b.percent <= 0);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final heading = this.heading ?? l10n.analyticsReadingTimeHeading;
    final subtitle = this.subtitle ?? l10n.analyticsReadingTimeSubtitle;
    final colors = context.colors;
    final typography = context.typography;

    if (emptyMessage != null && _isAllZero) {
      return AnalyticsSectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (heading.isNotEmpty) ...[
              AnalyticsCardHeading(title: heading, subtitle: subtitle),
              const AnalyticsCardRule(),
            ],
            Text(
              emptyMessage!,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    final peakPercent = buckets.fold<int>(
      0,
      (max, b) => b.percent > max ? b.percent : max,
    );

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (heading.isNotEmpty) ...[
            AnalyticsCardHeading(title: heading, subtitle: subtitle),
            const AnalyticsCardRule(),
          ],
          if (stats.isNotEmpty) ...[
            AnalyticsMetricGrid(
              metrics: [
                for (final s in stats)
                  AnalyticsMetric(label: s.label, value: s.value),
              ],
            ),
            if (buckets.isNotEmpty) const AnalyticsCardRule(),
          ],
          if (buckets.isEmpty) ...[
            const SizedBox(height: 12.0),
            Text(
              context.l10n.analyticsNoTimeData,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ] else
            for (var i = 0; i < buckets.length; i++) ...[
              if (i > 0) const SizedBox(height: 9.0),
              _PrayerTimeBar(
                bucket: buckets[i],
                isPeak:
                    buckets[i].percent > 0 && buckets[i].percent == peakPercent,
              ),
            ],
        ],
      ),
    );
  }
}

class _PrayerTimeBar extends StatelessWidget {
  const _PrayerTimeBar({required this.bucket, required this.isPeak});

  final PrayerTimeBucket bucket;
  final bool isPeak;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final fraction = (bucket.percent / 100).clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                bucket.label,
                style: typography.body.copyWith(
                  // Teks tidak dipudar: semua label tetap `ink` penuh.
                  color: colors.ink,
                  fontSize: 12.5,
                  fontWeight: isPeak ? FontWeight.w600 : FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8.0),
            Text(
              '${bucket.percent}%',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 11.5,
                fontWeight: isPeak ? FontWeight.w600 : FontWeight.w400,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4.0),
        // Hanya bilahnya yang dipudar untuk ember non-teratas — hue tetap satu,
        // yang berbeda cuma intensitas. Ember 0% tetap mendapat track kosong,
        // bukan bilah gradien selebar nol (yang visualnya sama dengan hilang).
        Opacity(
          opacity: isPeak ? 1.0 : 0.42,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3.0),
            child: SizedBox(
              height: 4.0,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: colors.edgeSoft)),
                  if (fraction > 0)
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: fraction,
                        // `DecoratedBox` butuh ukuran dari induknya — di dalam
                        // `Positioned.fill` ia mendapatkannya, sehingga gradient
                        // benar-benar tergambar.
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: qfProgressGradient(isDark: isDark),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
