/// Harga emas pasar dalam rupiah per gram.
class GoldPrice {
  final int pricePerGram;

  const GoldPrice({required this.pricePerGram});

  @override
  bool operator ==(Object other) =>
      other is GoldPrice && other.pricePerGram == pricePerGram;

  @override
  int get hashCode => pricePerGram.hashCode;
}
