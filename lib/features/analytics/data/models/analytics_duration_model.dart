import '../../../../core/data/reading_duration_parser.dart';
import '../../domain/entities/analytics_duration.dart';

/// Parser objek durasi untuk analitik personal.
///
/// Seluruh logika wire ada di [readingDurationFromJson] agar satu bentuk
/// payload hanya punya satu parser di seluruh aplikasi.
class AnalyticsDurationModel extends AnalyticsDuration {
  const AnalyticsDurationModel({
    required super.seconds,
    required super.minutes,
    required super.hours,
  });

  factory AnalyticsDurationModel.fromJson(Object? json) {
    final parsed = readingDurationFromJson(json);
    return AnalyticsDurationModel(
      seconds: parsed.seconds,
      minutes: parsed.minutes,
      hours: parsed.hours,
    );
  }

  Map<String, dynamic> toJson() {
    return readingDurationToJson(this);
  }
}
