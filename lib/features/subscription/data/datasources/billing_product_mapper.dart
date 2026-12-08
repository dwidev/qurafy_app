import 'package:in_app_purchase/in_app_purchase.dart';

import '../../domain/entities/billing_product.dart';

/// Memilih entri [ProductDetails] yang harus dipakai saat membeli.
///
/// Google Play mengembalikan satu `ProductDetails` per offer. Offer dengan fase
/// harga 0 (masa uji coba) adalah yang diinginkan; `rawPrice` adalah harga fase
/// pertama, jadi `0` menandai trial. Tanpa trial, entri pertama dipakai.
/// Plugin Android membaca `offerToken` dari `GooglePlayProductDetails` yang
/// dipilih dan mengirimkannya ke `launchBillingFlow`.
ProductDetails selectPurchaseDetails(List<ProductDetails> entries) {
  for (final entry in entries) {
    if (entry.rawPrice == 0) return entry;
  }
  return entries.first;
}

/// Mengelompokkan hasil `queryProductDetails` per SKU.
///
/// Harga yang ditampilkan diambil dari entri berbayar, bukan entri trial —
/// kalau tidak, kartu paket akan tampil `Rp0`.
({List<BillingProduct> products, Map<String, ProductDetails> purchasable})
mapBillingCatalog(ProductDetailsResponse response) {
  final grouped = <String, List<ProductDetails>>{};
  for (final details in response.productDetails) {
    (grouped[details.id] ??= <ProductDetails>[]).add(details);
  }

  final products = <BillingProduct>[];
  final purchasable = <String, ProductDetails>{};
  for (final entry in grouped.entries) {
    final entries = entry.value;
    purchasable[entry.key] = selectPurchaseDetails(entries);
    final paid = entries.firstWhere(
      (details) => details.rawPrice > 0,
      orElse: () => entries.first,
    );
    products.add(
      BillingProduct(
        productId: entry.key,
        price: paid.price,
        hasFreeTrial: entries.any((details) => details.rawPrice == 0),
      ),
    );
  }

  return (products: products, purchasable: purchasable);
}
