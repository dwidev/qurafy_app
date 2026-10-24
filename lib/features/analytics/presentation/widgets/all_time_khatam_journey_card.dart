import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import 'analytics_section_card.dart';

/// Satu baris riwayat khatam yang sudah selesai.
class CompletedPlanRecord {
  final String id;
  final String title;

  /// Lama pengerjaan, mis. "30 Hari".
  final String durationText;

  /// Tanggal selesai, sudah diformat, mis. "20 Mar 2026".
  final String finishedDate;

  final int totalMinutes;
  final double totalHours;

  /// Total waktu yang dipakai, mis. "12,5 jam" atau "45 mnt".
  ///
  /// Dihitung sekali di sini supaya widget tidak perlu memilih antara
  /// `totalMinutes`/`totalHours` di dalam build.
  String get readingTimeText => totalMinutes > 60
      ? '${totalHours.toStringAsFixed(1)} jam'
      : '$totalMinutes mnt';

  const CompletedPlanRecord({
    required this.id,
    required this.title,
    required this.durationText,
    required this.finishedDate,
    required this.totalMinutes,
    required this.totalHours,
  });
}

/// Kartu "Perjalanan Khatam Al-Qur'an" pada tab Sepanjang Waktu.
///
/// Bentuknya mengikuti kartu lain di halaman Statistik: satu shell kartu,
/// satu grid metrik, dan daftar bergaris rambut — bukan tumpukan kotak
/// berbingkai yang bersarang. Angka besar di kartu lain sudah menjadi pusat
/// halaman ini, jadi kartu ini sengaja tenang: judul, grid ringkas, lalu
/// riwayat yang bisa ditekan satu per satu.
class AllTimeKhatamJourneyCard extends StatelessWidget {
  final int totalKhatamCount;
  final int activePlanDays;
  final int totalVersesRead;
  final List<CompletedPlanRecord> completedPlans;

  const AllTimeKhatamJourneyCard({
    super.key,
    required this.totalKhatamCount,
    required this.activePlanDays,
    this.totalVersesRead = 0,
    required this.completedPlans,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final formattedVerses = NumberFormat(
      '#,###',
      'id_ID',
    ).format(totalVersesRead).replaceAll(',', '.');

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsCardHeading(
            title: "Perjalanan Khatam Al-Qur'an",
            subtitle: 'Rekap khatam yang sudah tuntas',
          ),
          const AnalyticsCardRule(),
          AnalyticsMetricGrid(
            metrics: [
              AnalyticsMetric(
                label: 'Khatam selesai',
                value: '$totalKhatamCount kali',
              ),
              AnalyticsMetric(
                label: 'Total ayat dibaca',
                value: '$formattedVerses ayat',
              ),
              AnalyticsMetric(
                label: 'Hari aktif',
                value: '$activePlanDays hari',
              ),
              AnalyticsMetric(
                label: 'Rata-rata per khatam',
                value: totalKhatamCount > 0
                    ? '${(activePlanDays / totalKhatamCount).round()} hari'
                    : '-',
              ),
            ],
          ),
          const AnalyticsCardRule(),
          if (completedPlans.isEmpty)
            _EmptyJourney(colors: colors, typography: typography)
          else ...[
            Text(
              'Riwayat khatam',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.0,
              ),
            ),
            const SizedBox(height: 2),
            for (var i = 0; i < completedPlans.length; i++) ...[
              if (i > 0) Container(height: 1.0, color: colors.edgeSoft),
              _PlanRow(plan: completedPlans[i]),
            ],
          ],
        ],
      ),
    );
  }
}

/// Baris riwayat khatam: judul + tanggal di kiri, lama pengerjaan di kanan.
///
/// Memakai pola yang sama dengan baris pembanding dan grid metrik — satu baris
/// teks, satu angka penegas, dipisah garis rambut. Tanpa kotak berbingkai.
class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.plan});

  final CompletedPlanRecord plan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: () => context.push(
        '${AppRouter.khatamArchivePath}/${Uri.encodeComponent(plan.id)}',
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9.0),
        child: Row(
          children: [
            // Penanda kecil, bukan kotak ikon besar: warnanya satu-satunya
            // aksen di daftar ini.
            Icon(LucideIcons.award, size: 15, color: colors.accent),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    plan.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Selesai ${plan.finishedDate} · ${plan.durationText} · '
                    '${plan.readingTimeText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 10.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Icon(LucideIcons.chevronRight, size: 14, color: colors.faint),
          ],
        ),
      ),
    );
  }
}

/// Keadaan kosong: satu kalimat penjelas, tanpa kotak berbingkai.
class _EmptyJourney extends StatelessWidget {
  const _EmptyJourney({required this.colors, required this.typography});

  final dynamic colors;
  final dynamic typography;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.award, size: 15, color: colors.faint),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Belum ada khatam yang selesai',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Selesaikan plan khatammu untuk melihat riwayat di sini.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    height: 1.4,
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
