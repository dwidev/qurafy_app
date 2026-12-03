import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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

    final l10n = context.l10n;

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsCardHeading(
            title: l10n.analyticsKhatamJourneyTitle,
            subtitle: l10n.analyticsKhatamJourneySubtitle,
          ),
          const AnalyticsCardRule(),
          AnalyticsMetricGrid(
            metrics: [
              AnalyticsMetric(
                label: l10n.analyticsMetricKhatamCompleted,
                value: l10n.analyticsTimesValue(totalKhatamCount),
              ),
              AnalyticsMetric(
                label: l10n.analyticsMetricVersesRead,
                value: l10n.analyticsVersesValue(totalVersesRead),
              ),
              AnalyticsMetric(
                label: l10n.analyticsMetricActiveDays,
                value: l10n.analyticsDaysValue(activePlanDays),
              ),
              AnalyticsMetric(
                label: l10n.analyticsMetricAveragePerKhatam,
                value: totalKhatamCount > 0
                    ? l10n.analyticsDaysValue(
                        (activePlanDays / totalKhatamCount).round(),
                      )
                    : '-',
              ),
            ],
          ),
          const AnalyticsCardRule(),
          if (completedPlans.isEmpty)
            _EmptyJourney(colors: colors, typography: typography)
          else ...[
            Text(
              l10n.analyticsKhatamJourneyHistoryLabel,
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
                    context.l10n.analyticsKhatamCompletedLine(
                      plan.finishedDate,
                      plan.durationText,
                      plan.totalMinutes > 60
                          ? '${plan.totalHours.toStringAsFixed(1)} ${context.l10n.analyticsUnitHours}'
                          : context.l10n.analyticsMinutesValue(
                              plan.totalMinutes,
                            ),
                    ),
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
                  context.l10n.analyticsKhatamJourneyEmptyTitle,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  context.l10n.analyticsKhatamJourneyEmptyBody,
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
