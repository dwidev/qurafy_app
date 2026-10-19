import '../../domain/entities/analytics_duration.dart';

/// Parser objek durasi terpadu dari wire (contract §8.1 & §8.2).
///
/// Bentuk wire:
/// ```json
/// { "seconds": 900, "minutes": 15, "hours": 0.3 }
/// ```
///
/// Toleran terhadap field yang hilang (fallback 0) sehingga payload lama atau
/// parsial tidak membuat parsing gagal.
class AnalyticsDurationModel extends AnalyticsDuration {
  const AnalyticsDurationModel({
    required super.seconds,
    required super.minutes,
    required super.hours,
  });

  factory AnalyticsDurationModel.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const AnalyticsDurationModel(seconds: 0, minutes: 0, hours: 0);
    }

    return AnalyticsDurationModel(
      seconds: (json['seconds'] as num?)?.toInt() ?? 0,
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      hours: (json['hours'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'seconds': seconds,
      'minutes': minutes,
      'hours': hours,
    };
  }
}
