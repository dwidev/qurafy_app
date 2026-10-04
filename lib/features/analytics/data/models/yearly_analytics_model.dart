import '../../domain/entities/yearly_analytics.dart';

class YearlyAnalyticsModel extends YearlyAnalytics {
  const YearlyAnalyticsModel({
    required super.year,
    required super.totals,
    required super.months,
  });

  factory YearlyAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return YearlyAnalyticsModel(
      year: json['year'] as int? ?? DateTime.now().year,
      totals: YearlyTotalsModel.fromJson(
        json['totals'] as Map<String, dynamic>? ?? {},
      ),
      months: (json['months'] as List<dynamic>? ?? [])
          .map(
            (e) => YearlyMonthBucketModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'year': year,
      'totals': (totals as YearlyTotalsModel).toJson(),
      'months': months
          .map((e) => (e as YearlyMonthBucketModel).toJson())
          .toList(),
    };
  }
}

class YearlyTotalsModel extends YearlyTotals {
  const YearlyTotalsModel({
    required super.totalDurationSeconds,
    required super.totalPagesRead,
    required super.totalSessionsCount,
    required super.activeDays,
  });

  factory YearlyTotalsModel.fromJson(Map<String, dynamic> json) {
    return YearlyTotalsModel(
      totalDurationSeconds: json['totalDurationSeconds'] as int? ?? 0,
      totalPagesRead: json['totalPagesRead'] as int? ?? 0,
      totalSessionsCount: json['totalSessionsCount'] as int? ?? 0,
      activeDays: json['activeDays'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalDurationSeconds': totalDurationSeconds,
      'totalPagesRead': totalPagesRead,
      'totalSessionsCount': totalSessionsCount,
      'activeDays': activeDays,
    };
  }
}

class YearlyMonthBucketModel extends YearlyMonthBucket {
  const YearlyMonthBucketModel({
    required super.monthNumber,
    required super.month,
    required super.isAvailable,
    super.totalDurationSeconds,
    super.totalPagesRead,
    super.totalSessionsCount,
    super.activeDays,
  });

  factory YearlyMonthBucketModel.fromJson(Map<String, dynamic> json) {
    final isAvailable = json['isAvailable'] as bool? ?? false;
    return YearlyMonthBucketModel(
      monthNumber: json['monthNumber'] as int? ?? 1,
      month: json['month'] as String? ?? '',
      isAvailable: isAvailable,
      totalDurationSeconds: isAvailable
          ? json['totalDurationSeconds'] as int?
          : null,
      totalPagesRead: isAvailable ? json['totalPagesRead'] as int? : null,
      totalSessionsCount: isAvailable
          ? json['totalSessionsCount'] as int?
          : null,
      activeDays: isAvailable ? json['activeDays'] as int? : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'monthNumber': monthNumber,
      'month': month,
      'isAvailable': isAvailable,
      'totalDurationSeconds': totalDurationSeconds,
      'totalPagesRead': totalPagesRead,
      'totalSessionsCount': totalSessionsCount,
      'activeDays': activeDays,
    };
  }
}
