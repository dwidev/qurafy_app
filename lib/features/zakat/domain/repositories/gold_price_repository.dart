abstract class GoldPriceRepository {
  /// Harga emas spot dalam rupiah per troy ounce.
  ///
  /// Memakai cache lokal selama masih segar. [forceRefresh] melewati cache,
  /// dan bila pengambilan gagal nilai cache lama hanya dipakai saat tidak
  /// memaksa refresh.
  Future<double> getIdrPerOunce({bool forceRefresh = false});
}
