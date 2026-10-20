import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

class CompletedPlanRecord {
  final String id;
  final String title;
  final String durationText;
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

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PERJALANAN KHATAM AL-QUR\'AN',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: totalKhatamCount > 0
                      ? colors.accentSoft
                      : colors.edgeSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$totalKhatamCount Kali Selesai',
                  style: typography.caption.copyWith(
                    color: totalKhatamCount > 0 ? colors.accent : colors.muted,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),

          // Total Ayat Banner Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    LucideIcons.bookOpenCheck,
                    size: 16,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL AYAT DIBACA',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 10.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '$formattedVerses Ayat',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 14.0,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$activePlanDays Hari Aktif',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),

          if (completedPlans.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 20.0,
                horizontal: 16.0,
              ),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.award, size: 28, color: colors.faint),
                  const SizedBox(height: 8),
                  Text(
                    'Belum Ada Khatam yang Selesai',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 13.0,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Selesaikan plan khatammu untuk melihat badge dan riwayat khatam di sini.',
                    textAlign: TextAlign.center,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            )
          else
            ...completedPlans.map((plan) {
              // Pakai `hours`/`minutes` langsung dari backend (contract §8.1)
              // — tanpa konversi detik→jam di klien.
              final durationDisplay = plan.totalMinutes > 60
                  ? '${plan.totalHours.toStringAsFixed(1)} Jam'
                  : '${plan.totalMinutes} mnt';

              return InkWell(
                onTap: () => context.push(
                  '${AppRouter.khatamArchivePath}/${Uri.encodeComponent(plan.id)}',
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.edgeSoft, width: 1),
                        ),
                        child: Icon(
                          LucideIcons.award,
                          size: 17,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.title,
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                                fontSize: 13.0,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Selesai ${plan.finishedDate} • ${plan.durationText}',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 11.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        durationDisplay,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
