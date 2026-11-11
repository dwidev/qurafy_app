/// Hasil hitung zakat maal dalam rupiah.
class ZakatCalculation {
  /// Berat emas yang menjadi batas nisab.
  static const int nisabGoldGrams = 85;

  /// Harta di bawah nisab tidak wajib dizakati.
  final int amount;
  final int goldPricePerGram;

  /// Harta wajib dizakati bila sudah mencapai [nisab].
  final int nisab;

  /// Nol bila harta belum mencapai nisab.
  final int zakatAmount;

  const ZakatCalculation({
    required this.amount,
    required this.goldPricePerGram,
    required this.nisab,
    required this.zakatAmount,
  });

  bool get isDue => zakatAmount > 0;

  @override
  bool operator ==(Object other) =>
      other is ZakatCalculation &&
      other.amount == amount &&
      other.goldPricePerGram == goldPricePerGram &&
      other.nisab == nisab &&
      other.zakatAmount == zakatAmount;

  @override
  int get hashCode => Object.hash(amount, goldPricePerGram, nisab, zakatAmount);
}
