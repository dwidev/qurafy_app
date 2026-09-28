/// Perhitungan Mode Jeda (lihat `docs/mode-jeda.md` §5.2).
///
/// Rumusnya milik server: target baru = target lama + seluruh hari jeda, dan
/// jadwal disusun ulang dari posisi bacaan terakhir yang benar-benar terekam.
/// Fungsi di sini murni untuk pratinjau sebelum request dikirim — setelah
/// response diterima, angka server yang dipakai, bukan hitungan klien.
class PlanPauseCalculator {
  PlanPauseCalculator._();

  /// Membuang jam dari sebuah tanggal, supaya selisih hari tidak terpengaruh
  /// waktu request.
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Panjang satu jeda, inklusif: 18 Sep s/d 20 Sep = 3 hari.
  ///
  /// Rentang terbalik menghasilkan 0, bukan angka negatif — pemanggil yang
  /// memutuskan apa yang ditampilkan saat tanggalnya tidak valid.
  static int pauseLengthInDays({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final start = dateOnly(startDate);
    final end = dateOnly(endDate);
    if (end.isBefore(start)) return 0;
    return end.difference(start).inDays + 1;
  }

  /// Tanggal target setelah digeser [totalShiftDays].
  ///
  /// [totalShiftDays] = shift yang sudah tercatat pada jeda-jeda sebelumnya
  /// ditambah rentang jeda yang sedang berjalan.
  static DateTime projectedTargetDate({
    required DateTime targetDate,
    required int totalShiftDays,
  }) => dateOnly(targetDate).add(Duration(days: totalShiftDays));
}
