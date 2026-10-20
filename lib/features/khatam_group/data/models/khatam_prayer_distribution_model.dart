import '../../../analytics/data/models/analytics_duration_model.dart';
import '../../domain/entities/khatam_group_analytics.dart';

/// DTO [KhatamPrayerDistribution] (`docs/api-contract.md` §3.20.14).
///
/// Field `prayerDistribution` di `GroupAnalytics`: jumlah **sesi baca grup**
/// yang dimulai pada tiap ember waktu sholat, dihitung server dari
/// `startedAt` sesi asli. Semua kunci opsional — absen berarti 0.
class KhatamPrayerDistributionModel extends KhatamPrayerDistribution {
  const KhatamPrayerDistributionModel({
    super.subuh,
    super.dhuha,
    super.dzuhur,
    super.ashar,
    super.maghrib,
    super.isya,
    super.night,
    super.total,
    super.primeTimeWindow,
  });

  factory KhatamPrayerDistributionModel.fromJson(Map<String, dynamic> json) {
    return KhatamPrayerDistributionModel(
      subuh: json['subuh'] as int? ?? 0,
      dhuha: json['dhuha'] as int? ?? 0,
      dzuhur: json['dzuhur'] as int? ?? 0,
      ashar: json['ashar'] as int? ?? 0,
      maghrib: json['maghrib'] as int? ?? 0,
      isya: json['isya'] as int? ?? 0,
      night: json['night'] as int? ?? 0,
      total: AnalyticsDurationModel.fromJson(json['total']),
      primeTimeWindow: json['primeTimeWindow'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'subuh': subuh,
    'dhuha': dhuha,
    'dzuhur': dzuhur,
    'ashar': ashar,
    'maghrib': maghrib,
    'isya': isya,
    'night': night,
    'total': (total as AnalyticsDurationModel).toJson(),
    'primeTimeWindow': primeTimeWindow,
  };
}
