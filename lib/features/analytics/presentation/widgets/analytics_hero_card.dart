import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../widgets/analytics_section_card.dart';

class AnalyticsMetricItem {
  final String label;
  final String value;

  const AnalyticsMetricItem({required this.label, required this.value});
}

/// Kartu puncak halaman Statistik: satu angka besar, satu kalimat konteks,
/// lalu seluruh angka pendukung dalam grid metrik.
///
/// Bentuknya mengikuti kartu arsip khatam: angka utama memakai huruf suara
/// (Lora) 42px w600 dengan tracking rapat, keterangan tanggal 11px muted, dan
/// angka pendukung diletakkan di grid dua kolom berpembagi rambut. Tidak ada
/// chip berwarna selain indikator selisih persen, karena halaman ini memang
/// monokrom — satu-satunya warna adalah hijau pada bilah progres.
class AnalyticsHeroCard extends StatelessWidget {
  final String dateRange;
  final String primaryValue;
  final String primaryUnit;
  final String subtitle;
  final String? percentageDeltaText;
  final bool isPositiveDelta;

  /// Angka pendukung. Bila kosong, grid tidak dirender sama sekali sehingga
  /// kartu tidak menyisakan garis pemisah yang menggantung.
  final List<AnalyticsMetric> metrics;

  const AnalyticsHeroCard({
    super.key,
    required this.dateRange,
    required this.primaryValue,
    required this.primaryUnit,
    required this.subtitle,
    this.percentageDeltaText,
    this.isPositiveDelta = true,
    this.metrics = const [],
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris identitas periode + selisih. Tanggal memakai caption 11px
          // bertracking 0.2 seperti label tanggal pada kartu arsip.
          Row(
            children: [
              Expanded(
                child: Text(
                  dateRange,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    letterSpacing: 0.2,
                    height: 1.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (percentageDeltaText != null) ...[
                const SizedBox(width: 8),
                _DeltaChip(
                  text: percentageDeltaText!,
                  isPositive: isPositiveDelta,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Angka utama. `bottom: 6` pada satuan menjaga baseline huruf kecil
          // tidak menempel di dasar angka 42px.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                primaryValue,
                style: typography.fontVoice.copyWith(
                  fontSize: 42.0,
                  // Satu-satunya elemen tebal di kartu ini. Huruf suara sudah
                  // punya karakter kuat; w600 cukup.
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                  height: 1.0,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Text(
                  primaryUnit,
                  style: typography.body.copyWith(
                    fontSize: 15.0,
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: typography.body.copyWith(
              fontSize: 13.0,
              height: 1.5,
              color: colors.muted,
            ),
          ),
          if (metrics.isNotEmpty) ...[
            const AnalyticsCardRule(),
            AnalyticsMetricGrid(metrics: metrics),
            const AnalyticsCardRule(verticalPadding: 0),
          ],
        ],
      ),
    );
  }
}

/// Indikator selisih terhadap periode pembanding.
///
/// Tetap satu-satunya elemen berwarna di kartu, tapi dibuat seringan mungkin:
/// latar lembut, tanpa border, ikon 11px. Arah turun memakai `muted` alih-alih
/// merah — angka turun bukan kegagalan, dan halaman ini tidak memakai warna
/// peringatan di mana pun.
class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.text, required this.isPositive});

  final String text;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isPositive ? colors.accentFaint : colors.edgeSoft,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive ? LucideIcons.trendingUp : LucideIcons.trendingDown,
            size: 10,
            color: isPositive ? colors.accent : colors.muted,
          ),
          const SizedBox(width: 3),
          Text(
            text,
            style: typography.caption.copyWith(
              color: isPositive ? colors.accent : colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
