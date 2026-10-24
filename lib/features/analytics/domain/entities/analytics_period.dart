/// Tab periode `GET /analytics` (contract §8.1).
///
/// Sejak kontrak baru, `period` adalah parameter **wajib** yang memilih dua
/// hal sekaligus:
///
/// 1. cabang `overview` yang dikirim server (`weekly`/`monthly`/`yearly`/
///    tanpa rincian untuk `all`), dan
/// 2. rentang yang dipakai `speedInsight` — `timeDistribution`,
///    `primeTimeWindow`, dan `averageMinutesPerPage`. Keduanya selalu memakai
///    rentang yang sama, sehingga tab kosong menghasilkan distribusi semua `0`.
///
/// Server menormalkan nilai kosong/tak dikenal ke `all`, jadi klien tidak perlu
/// mengirim fallback sendiri.
enum AnalyticsPeriod {
  /// Minggu aktif: Senin–hari ini, atau Senin–Minggu penuh bila `weekOffset > 0`.
  /// `overview.weekly` berisi 7 batang.
  week('week'),

  /// Bulan `month`/`year` terpilih. `overview.monthly` berisi kalender +
  /// `weeksBreakdown`.
  month('month'),

  /// Tahun kalender `year` sebagai 12 bucket bulan. `overview.yearly` berisi
  /// bulan 1–12. Endpoint terpisah `/analytics/yearly` sudah dihapus, jadi tab
  /// tahunan memakai nilai ini.
  year('year'),

  /// Sepanjang waktu. Tidak ada rincian rentang; `completedPlans` hadir di sini.
  all('all');

  const AnalyticsPeriod(this.wire);

  /// Nilai yang dikirim sebagai query parameter `period`.
  final String wire;
}
