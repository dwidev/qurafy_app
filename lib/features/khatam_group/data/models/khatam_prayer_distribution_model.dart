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
    super.totalSeconds,
    super.totalMinutes,
    super.primeTimeWindow,
  });

  factory KhatamPrayerDistributionModel.fromJson(Map<String, dynamic> json) {
    final totalSeconds = json['totalSeconds'] as int? ?? 0;
    return KhatamPrayerDistributionModel(
      subuh: json['subuh'] as int? ?? 0,
      dhuha: json['dhuha'] as int? ?? 0,
      dzuhur: json['dzuhur'] as int? ?? 0,
      ashar: json['ashar'] as int? ?? 0,
      maghrib: json['maghrib'] as int? ?? 0,
      isya: json['isya'] as int? ?? 0,
      night: json['night'] as int? ?? 0,
      totalSeconds: totalSeconds,
      // `totalMinutes` baru ada di kontrak terbaru (§3.20.14). Payload lama
      // hanya punya `totalSeconds` — jatuhkan ke hitungan yang **sama** dengan
      // `timeutil.SecondsToMinutes` server (pembulatan terdekat, minimum 1
      // menit bila > 0 detik) supaya tampilan tak berubah-tak konsisten.
      totalMinutes:
          json['totalMinutes'] as int? ?? _secondsToMinutes(totalSeconds),
      primeTimeWindow: json['primeTimeWindow'] as String? ?? '',
    );
  }

  /// Cermin dari `timeutil.SecondsToMinutes`: pembulatan ke menit terdekat,
  /// dengan lantai 1 menit selama masih ada detik (> 0).
  static int _secondsToMinutes(int seconds) {
    if (seconds <= 0) return 0;
    final minutes = (seconds / 60).round();
    return minutes < 1 ? 1 : minutes;
  }

  Map<String, dynamic> toJson() => {
    'subuh': subuh,
    'dhuha': dhuha,
    'dzuhur': dzuhur,
    'ashar': ashar,
    'maghrib': maghrib,
    'isya': isya,
    'night': night,
    'totalSeconds': totalSeconds,
    'totalMinutes': totalMinutes,
    'primeTimeWindow': primeTimeWindow,
  };
}
