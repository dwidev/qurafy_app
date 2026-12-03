import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../widgets/analytics_section_card.dart';

/// Satu baris pembanding: label, nilai periode lalu → periode ini, selisih.
class PeriodComparisonRow {
  final String label;
  final String previousValue;
  final String currentValue;
  final String deltaText;
  final bool isPositive;

  const PeriodComparisonRow({
    required this.label,
    required this.previousValue,
    required this.currentValue,
    required this.deltaText,
    required this.isPositive,
  });

  /// Nama lama dipertahankan agar pemanggil lama tetap kompatibel.
  String get thisWeekValue => currentValue;
  String get lastWeekValue => previousValue;
}

/// Kartu perbandingan periode (minggu / bulan) dengan tata letak seragam
/// halaman Statistik.
///
/// Tiap baris memakai pola "label di kiri, dua angka di kanan" dan dipisah
/// garis rambut — bahasa yang sama dengan grid metrik, bukan tabel sendiri.
/// Sebelumnya minggu dan bulan punya dua widget berbeda dengan kode nyaris
/// identik; kini keduanya memakai widget ini sehingga perubahan gaya cukup
/// di satu tempat.
///
/// Alias tipe lama (`WeeklyMetricComparison`, `MonthlyMetricComparison`)
/// dipertahankan di file masing-masing agar impor yang ada tidak pecah.
class PeriodComparisonCard extends StatelessWidget {
  const PeriodComparisonCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.rows,
    this.previousLabel,
    this.currentLabel,
    this.monthly = false,
  });

  final String title;
  final String subtitle;
  final List<PeriodComparisonRow> rows;

  /// Keterangan kecil di atas dua kolom angka, mis. "Minggu lalu" / "Minggu ini".
  final String? previousLabel;
  final String? currentLabel;

  /// `true` = kartu perbandingan bulanan, `false` = mingguan.
  final bool monthly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    if (rows.isEmpty) return const SizedBox.shrink();

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsCardHeading(
            title: title.isEmpty
                ? (monthly
                      ? l10n.analyticsComparisonMonthlyTitle
                      : l10n.analyticsComparisonWeeklyTitle)
                : title,
            subtitle: subtitle.isEmpty
                ? (monthly
                      ? l10n.analyticsComparisonMonthlySubtitle
                      : l10n.analyticsComparisonWeeklySubtitle)
                : subtitle,
          ),
          const AnalyticsCardRule(),
          // Kepala kolom angka. Kecil dan `faint` supaya tidak bersaing
          // dengan angkanya sendiri.
          Row(
            children: [
              const Expanded(child: SizedBox.shrink()),
              SizedBox(
                width: 78,
                child: Text(
                  previousLabel ?? l10n.analyticsComparisonPrevious,
                  textAlign: TextAlign.right,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 78,
                child: Text(
                  currentLabel ?? l10n.analyticsComparisonCurrent,
                  textAlign: TextAlign.right,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 52,
                child: Text(
                  l10n.analyticsComparisonDifference,
                  textAlign: TextAlign.right,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Container(height: 1.0, color: colors.edgeSoft),
            _ComparisonRow(row: rows[i]),
          ],
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.row});

  final PeriodComparisonRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final hasDelta = row.previousValue != row.currentValue;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.label,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 13.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              row.previousValue,
              textAlign: TextAlign.right,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 78,
            child: Text(
              row.currentValue,
              textAlign: TextAlign.right,
              style: typography.body.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.ink,
                fontSize: 13.0,
                letterSpacing: -0.1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: hasDelta
                ? Text(
                    row.deltaText,
                    textAlign: TextAlign.right,
                    style: typography.caption.copyWith(
                      color: row.isPositive ? colors.accent : colors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5,
                    ),
                  )
                : Text(
                    '—',
                    textAlign: TextAlign.right,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.5,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
