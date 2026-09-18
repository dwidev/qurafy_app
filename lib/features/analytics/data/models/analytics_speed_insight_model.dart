import '../../domain/entities/analytics_speed_insight.dart';

class TimeDistributionModel extends TimeDistribution {
  const TimeDistributionModel({
    required super.subuh,
    required super.dhuha,
    required super.dzuhur,
    required super.ashar,
    required super.maghrib,
    required super.isya,
    required super.night,
  });

  factory TimeDistributionModel.fromJson(Map<String, dynamic> json) {
    return TimeDistributionModel(
      subuh: json['subuh'] as int? ?? 0,
      dhuha: json['dhuha'] as int? ?? 0,
      dzuhur: json['dzuhur'] as int? ?? 0,
      ashar: json['ashar'] as int? ?? 0,
      maghrib: json['maghrib'] as int? ?? 0,
      isya: json['isya'] as int? ?? 0,
      night: json['night'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'subuh': subuh,
      'dhuha': dhuha,
      'dzuhur': dzuhur,
      'ashar': ashar,
      'maghrib': maghrib,
      'isya': isya,
      'night': night,
    };
  }
}

class AnalyticsSpeedInsightModel extends AnalyticsSpeedInsight {
  const AnalyticsSpeedInsightModel({
    required super.averageMinutesPerPage,
    required super.primeTimeWindow,
    required super.timeDistribution,
  });

  factory AnalyticsSpeedInsightModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsSpeedInsightModel(
      averageMinutesPerPage:
          (json['averageMinutesPerPage'] as num?)?.toDouble() ?? 0.0,
      primeTimeWindow: json['primeTimeWindow'] as String? ?? '',
      timeDistribution: json['timeDistribution'] != null
          ? TimeDistributionModel.fromJson(
              json['timeDistribution'] as Map<String, dynamic>,
            )
          : const TimeDistributionModel(
              subuh: 0,
              dhuha: 0,
              dzuhur: 0,
              ashar: 0,
              maghrib: 0,
              isya: 0,
              night: 0,
            ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'averageMinutesPerPage': averageMinutesPerPage,
      'primeTimeWindow': primeTimeWindow,
      'timeDistribution': (timeDistribution as TimeDistributionModel).toJson(),
    };
  }
}
