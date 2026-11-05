import 'period_comparison_card.dart';

export 'period_comparison_card.dart' show PeriodComparisonRow;

/// Nama lama untuk [PeriodComparisonRow] — dipakai mapper mingguan.
typedef WeeklyMetricComparison = PeriodComparisonRow;

/// Kartu perbandingan mingguan.
///
/// Isinya kini ditangani [PeriodComparisonCard] bersama tab bulanan, sehingga
/// kedua tab memakai satu tata letak dan satu gaya.
class WeeklyComparisonCard extends PeriodComparisonCard {
  const WeeklyComparisonCard({
    super.key,
    required List<PeriodComparisonRow> comparisons,
  }) : super(
         title: 'Perbandingan mingguan',
         subtitle: 'Minggu ini dibanding minggu lalu',
         rows: comparisons,
         previousLabel: 'Lalu',
         currentLabel: 'Kini',
       );
}
