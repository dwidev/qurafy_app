import '../../domain/entities/analytics_data.dart';
import 'analytics_comparison_model.dart';
import 'analytics_speed_insight_model.dart';
import 'analytics_summary_model.dart';
import 'completed_plan_model.dart';
import 'monthly_overview_model.dart';
import 'recent_session_model.dart';
import 'weekly_overview_model.dart';
import 'yearly_analytics_model.dart';

/// Parser `GET /analytics` untuk semua tab periode (contract §8.1).
///
/// Server hanya mengirim cabang `overview` yang relevan dengan `period`, dan
/// **tidak mengirim** field lain sama sekali. Karena itu setiap cabang dibaca
/// secara defensif: absen berarti `null`, bukan objek kosong. Ini juga membuat
/// payload lama (sebelum kontrak baru) tetap terbaca selama bentuk field-nya
/// cocok.
class AnalyticsResponseModel extends AnalyticsData {
  const AnalyticsResponseModel({
    required super.summary,
    required super.speedInsight,
    required super.overviewType,
    super.rangeStart,
    super.rangeEnd,
    super.comparison,
    super.weekly,
    super.monthly,
    super.yearly,
    super.recentSessions,
    super.completedPlans,
  });

  factory AnalyticsResponseModel.fromJson(Map<String, dynamic> json) {
    final overview = json['overview'] as Map<String, dynamic>?;
    final range = json['range'] as Map<String, dynamic>?;

    // `overview.type` adalah sumber kebenaran cabang mana yang terisi. Bila
    // server tidak mengirimnya (payload lama), turunkan dari field yang ada
    // agar UI tetap punya pegangan.
    final type = overview?['type'] as String? ?? _inferType(json, overview);

    return AnalyticsResponseModel(
      overviewType: type,
      rangeStart: _parseDate(range?['start']),
      rangeEnd: _parseDate(range?['end']),
      summary: AnalyticsSummaryModel.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
      speedInsight: AnalyticsSpeedInsightModel.fromJson(
        json['speedInsight'] as Map<String, dynamic>? ?? {},
      ),
      // Hanya tab week & month yang membawa comparison.
      comparison: json['comparison'] != null
          ? AnalyticsComparisonModel.fromJson(
              json['comparison'] as Map<String, dynamic>,
            )
          : null,
      weekly: _readBranch(
        overview,
        'weekly',
        json['weeklyOverview'],
      )?.let(WeeklyOverviewModel.fromJson),
      monthly: _readBranch(
        overview,
        'monthly',
        json['monthlyOverview'],
      )?.let(MonthlyOverviewModel.fromJson),
      yearly: _readBranch(overview, 'yearly', null)?.let(
        (branch) => YearlyAnalyticsModel.fromJson(
          // `overview.yearly` sudah berisi `year`, `totals`, dan `months`
          // sekaligus — tidak perlu dibungkus lagi.
          branch,
        ),
      ),
      recentSessions: (json['recentSessions'] as List<dynamic>? ?? [])
          .map(
            (item) => RecentSessionModel.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      completedPlans: (json['completedPlans'] as List<dynamic>? ?? [])
          .map(
            (item) => CompletedPlanModel.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  /// Cabang dari `overview.<name>`; jatuh ke field top-level lama bila ada.
  static Map<String, dynamic>? _readBranch(
    Map<String, dynamic>? overview,
    String name,
    Object? legacy,
  ) {
    final fromOverview = overview?[name];
    if (fromOverview is Map<String, dynamic>) return fromOverview;
    if (legacy is Map<String, dynamic>) return legacy;
    return null;
  }

  /// Payload tanpa `overview.type`: tebak dari cabang mana yang terkirim.
  static String _inferType(
    Map<String, dynamic> json,
    Map<String, dynamic>? overview,
  ) {
    if (overview?['yearly'] != null) return 'yearly';
    if (overview?['monthly'] != null || json['monthlyOverview'] != null) {
      return 'monthly';
    }
    if (overview?['weekly'] != null || json['weeklyOverview'] != null) {
      return 'weekly';
    }
    return 'allTime';
  }

  static DateTime? _parseDate(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }

  Map<String, dynamic> toJson() {
    return {
      'range': {
        'start': rangeStart?.toIso8601String().split('T').first,
        'end': rangeEnd?.toIso8601String().split('T').first,
      },
      'summary': (summary as AnalyticsSummaryModel).toJson(),
      'speedInsight': (speedInsight as AnalyticsSpeedInsightModel).toJson(),
      if (comparison != null)
        'comparison': (comparison! as AnalyticsComparisonModel).toJson(),
      'overview': {
        'type': overviewType,
        if (weekly != null) 'weekly': (weekly! as WeeklyOverviewModel).toJson(),
        if (monthly != null)
          'monthly': (monthly! as MonthlyOverviewModel).toJson(),
        if (yearly != null)
          'yearly': (yearly! as YearlyAnalyticsModel).toJson(),
      },
      'recentSessions': recentSessions
          .map((item) => (item as RecentSessionModel).toJson())
          .toList(),
      'completedPlans': completedPlans
          .map((item) => (item as CompletedPlanModel).toJson())
          .toList(),
    };
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T value) fn) => fn(this);
}
