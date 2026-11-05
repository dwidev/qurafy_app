import 'period_comparison_card.dart';

export 'period_comparison_card.dart' show PeriodComparisonRow;

/// Nama lama untuk [PeriodComparisonRow] — dipakai mapper bulanan.
typedef MonthlyMetricComparison = PeriodComparisonRow;

/// Kartu perbandingan bulanan.
///
/// Sama seperti mingguan, isinya ditangani [PeriodComparisonCard] agar kedua
/// tab memakai satu tata letak.
class MonthlyComparisonCard extends PeriodComparisonCard {
  const MonthlyComparisonCard({
    super.key,
    required List<PeriodComparisonRow> comparisons,
    super.title = 'Perbandingan bulanan',
  }) : super(
         subtitle: 'Bulan ini dibanding bulan lalu',
         rows: comparisons,
         previousLabel: 'Lalu',
         currentLabel: 'Kini',
       );
}
