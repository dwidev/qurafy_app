import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import 'home_card.dart';

/// Kartu ringkasan statistik & progres khatam personal.
///
/// Dibuat ringkas dan terpadu agar tidak membebani vertikal dashboard:
/// 1. Baris atas: nama target di kiri, angka persen di kanan.
/// 2. Bilah progres tipis (6px).
/// 3. Baris metrik mikro 3 kolom (Streak, Sisa target, Target selesai) tanpa
///    kontainer tumpuk berlebih.
class KhatamAnalyticsCard extends StatelessWidget {
  final VoidCallback? onTap;
  final String? title;
  final int? percent;
  final int? currentDay;
  final int? totalDays;
  final String? streak;
  final String? sisaHari;
  final String? targetKhatam;

  const KhatamAnalyticsCard({
    super.key,
    this.onTap,
    this.title,
    this.percent,
    this.currentDay,
    this.totalDays,
    this.streak,
    this.sisaHari,
    this.targetKhatam,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final progressVal = ((percent ?? 0) / 100.0).clamp(0.0, 1.0);

    return HomeCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Judul di kiri, Persen di kanan
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ?? 'Target Khatam',
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 15.0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currentDay != null && totalDays != null
                          ? 'Hari $currentDay dari $totalDays hari'
                          : 'Rencana khatam aktif',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${percent ?? 0}%',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 22.0,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Bilah progres ramping
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: LinearProgressIndicator(
              value: progressVal,
              backgroundColor: colors.edgeSoft,
              color: colors.accent,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 14),

          // Tiga kolom metrik mikro terpadu
          Row(
            children: [
              _buildMetricCol('Streak', streak ?? '0 Hari', colors, typography),
              Container(width: 1, height: 20, color: colors.edgeSoft),
              _buildMetricCol(
                'Sisa target',
                sisaHari ?? '30 Hari',
                colors,
                typography,
              ),
              Container(width: 1, height: 20, color: colors.edgeSoft),
              _buildMetricCol(
                'Target selesai',
                targetKhatam ?? '30 Hari lagi',
                colors,
                typography,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Satu kolom metrik mikro: label di atas, nilai di bawah.
  Widget _buildMetricCol(
    String label,
    String value,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: typography.body.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.ink,
                fontSize: 13.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
