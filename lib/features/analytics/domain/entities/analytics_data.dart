import 'package:equatable/equatable.dart';

import 'analytics_comparison.dart';
import 'analytics_speed_insight.dart';
import 'analytics_summary.dart';
import 'completed_plan_item.dart';
import 'monthly_overview.dart';
import 'recent_session_item.dart';
import 'weekly_overview.dart';
import 'yearly_analytics.dart';

/// Satu payload `GET /analytics` untuk **semua** tab periode (contract §8.1).
///
/// Sejak kontrak baru, tab tahunan tidak lagi punya endpoint sendiri: server
/// memilih cabang `overview` sesuai `period` yang diminta. Yang dikirim hanya
/// cabang yang relevan, jadi field lain **tidak ada sama sekali** — bukan
/// `null`. Karena itu semua cabang di sini nullable, dan UI wajib memilih
/// berdasarkan [overviewType] alih-alih menebak dari isi field.
///
/// | `period` | `overview` terisi | `comparison` | `recentSessions` | `completedPlans` |
/// |---|---|---|---|---|
/// | `week` | [weekly] | ada | ada | – |
/// | `month` | [monthly] | ada | – | – |
/// | `year` | [yearly] | – | – | – |
/// | `all` | tidak ada rincian | – | – | ada |
class AnalyticsData extends Equatable {
  /// Rentang yang benar-benar dipakai server. Untuk `period=week` nilai ini
  /// sudah memperhitungkan `weekOffset`, jadi UI cukup menampilkannya apa
  /// adanya alih-alih menghitung ulang tanggal.
  final DateTime? rangeStart;
  final DateTime? rangeEnd;

  final AnalyticsSummary summary;
  final AnalyticsSpeedInsight speedInsight;

  /// Hanya hadir pada tab `week` dan `month` (kontrak §8.1).
  final AnalyticsComparison? comparison;

  /// Cabang `overview` yang terisi. Tepat satu yang non-null, sesuai
  /// [overviewType]; `all` tidak membawa rincian rentang sehingga ketiganya
  /// null.
  final WeeklyOverview? weekly;
  final MonthlyOverview? monthly;
  final YearlyAnalytics? yearly;

  /// `overview.type` dari wire: `weekly`, `monthly`, `yearly`, atau `allTime`.
  final String overviewType;

  /// Hanya hadir pada tab `week`.
  final List<RecentSessionItem> recentSessions;

  /// Hanya hadir pada tab `all`.
  final List<CompletedPlanItem> completedPlans;

  const AnalyticsData({
    required this.summary,
    required this.speedInsight,
    required this.overviewType,
    this.rangeStart,
    this.rangeEnd,
    this.comparison,
    this.weekly,
    this.monthly,
    this.yearly,
    this.recentSessions = const [],
    this.completedPlans = const [],
  });

  /// Cabang `week` aktif.
  bool get isWeekly => overviewType == 'weekly';

  /// Cabang `month` aktif.
  bool get isMonthly => overviewType == 'monthly';

  /// Cabang `year` aktif.
  bool get isYearly => overviewType == 'yearly';

  /// Cabang `all` aktif: tidak ada rincian rentang, hanya total + plan selesai.
  bool get isAllTime => overviewType == 'allTime';

  /// `dailyTargetMinutes` hanya masuk akal di tab mingguan. Dipakai grafik
  /// batang sebagai garis target; di cabang lain nilainya tidak ada.
  int? get dailyTargetMinutes => weekly?.dailyTargetMinutes;

  @override
  List<Object?> get props => [
    rangeStart,
    rangeEnd,
    summary,
    speedInsight,
    comparison,
    weekly,
    monthly,
    yearly,
    overviewType,
    recentSessions,
    completedPlans,
  ];
}
