import 'package:equatable/equatable.dart';

/// Produk toko yang relevan untuk layar paket: SKU dan harga resmi dari toko.
///
/// Harga **tidak** berasal dari katalog server (`docs/api-contract.md` §9.1.3):
/// Play Store mengirim harga per region, mata uang, dan pajak lokal.
class BillingProduct extends Equatable {
  final String productId;

  /// Harga terformat dari toko, mis. `Rp29.000`.
  final String price;

  /// Benar bila produk punya offer dengan fase harga 0 (masa uji coba).
  final bool hasFreeTrial;

  /// `offerToken` dari offer yang dipilih saat katalog dimuat.
  ///
  /// Play menolak `launchBillingFlow` untuk langganan tanpa token ini, jadi
  /// token dibawa bersama produk dan dipakai apa adanya saat membeli.
  final String? offerToken;

  const BillingProduct({
    required this.productId,
    required this.price,
    this.hasFreeTrial = false,
    this.offerToken,
  });

  @override
  List<Object?> get props => [productId, price, hasFreeTrial, offerToken];
}
