/// Sumber bacaan saat sesi dicatat (`docs/api-contract.md` §3.10/§3.12/§3.20.20).
///
/// Hanya penanda — tidak mengubah validasi posisi, batas durasi, maupun
/// perhitungan streak/milestone/analitik.
enum ReadingSource {
  /// Dibaca dari aplikasi (reader ayat atau mushaf in-app).
  app('app'),

  /// Dibaca dari mushaf fisik; aplikasi hanya mencatat timer.
  physical('physical');

  const ReadingSource(this.wireValue);

  /// Nilai yang dikirim ke API (`app`/`physical`).
  final String wireValue;
}
