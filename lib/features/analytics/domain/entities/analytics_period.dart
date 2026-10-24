/// Rentang hitung `speedInsight` pada `GET /analytics` (contract §8.1).
///
/// Backend menerima `?period=` dan memakai nilai itu untuk membatasi
/// `timeDistribution`, `primeTimeWindow`, dan `averageMinutesPerPage` ke
/// rentang yang dimaksud. Tanpa parameter ini, ketiganya dihitung sepanjang
/// masa — sehingga saat pengguna membuka tab "Mingguan", kartu distribusi waktu
/// tetap menampilkan angka sepanjang masa dan tidak cocok dengan periode yang
/// sedang dilihat.
///
/// Bentuk respons **tidak berubah**; hanya nilai insight yang berbeda.
enum AnalyticsPeriod {
  /// Minggu aktif: Senin–hari ini, atau Senin–Minggu penuh bila `weekOffset > 0`.
  week('week'),

  /// Bulan `month`/`year` terpilih.
  month('month'),

  /// 1 Jan–31 Des tahun `year`.
  year('year'),

  /// Seluruh sesi, tanpa batas rentang.
  all('all');

  const AnalyticsPeriod(this.wire);

  /// Nilai yang dikirim sebagai query parameter `period`.
  final String wire;

  /// `null` berarti parameter tidak dikirim, sehingga server memakai perilaku
  /// bawaannya (seluruh jendela `dailyStats`). Dipakai saat pemanggil memang
  /// tidak peduli rentang insight.
  String? get queryValue => wire;
}
