import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../domain/entities/billing_product.dart';

/// Memilih entri [ProductDetails] yang harus dipakai saat membeli.
///
/// Dipakai untuk produk non-langganan atau platform yang tidak membawa daftar
/// offer. `rawPrice` adalah harga fase pertama, jadi `0` menandai trial.
ProductDetails selectPurchaseDetails(List<ProductDetails> entries) {
  for (final entry in entries) {
    if (entry.rawPrice == 0) return entry;
  }
  return entries.first;
}

/// Indeks offer yang dibeli: offer dengan fase harga 0 (trial) didahulukan,
/// lalu yang fase trial-nya 7 hari; tanpa trial, base plan pertama.
int selectOfferIndex(List<SubscriptionOfferDetailsWrapper> offers) {
  if (offers.isEmpty) return 0;

  bool isFree(PricingPhaseWrapper phase) => phase.priceAmountMicros == 0;
  final free = [
    for (var i = 0; i < offers.length; i++)
      if (offers[i].pricingPhases.any(isFree)) i,
  ];
  if (free.isEmpty) return 0;

  for (final index in free) {
    if (offers[index].pricingPhases.any(
      (phase) => isFree(phase) && phase.billingPeriod == 'P7D',
    )) {
      return index;
    }
  }
  return free.first;
}

/// Daftar offer langganan dari satu SKU, atau `null` bila produk tidak
/// membawanya (non-langganan / StoreKit).
List<SubscriptionOfferDetailsWrapper>? _subscriptionOffers(
  List<ProductDetails> entries,
) {
  for (final entry in entries) {
    if (entry is! GooglePlayProductDetails) continue;
    final offers = entry.productDetails.subscriptionOfferDetails;
    return (offers == null || offers.isEmpty) ? null : offers;
  }
  return null;
}

PricingPhaseWrapper? _firstPaidPhase(SubscriptionOfferDetailsWrapper offer) {
  for (final phase in offer.pricingPhases) {
    if (phase.priceAmountMicros > 0) return phase;
  }
  return null;
}

ProductDetails _detailsForOffer(List<ProductDetails> entries, int index) {
  for (final entry in entries) {
    if (entry is GooglePlayProductDetails && entry.subscriptionIndex == index) {
      return entry;
    }
  }
  return entries.first;
}

/// Mengelompokkan hasil `queryProductDetails` per SKU.
///
/// Offer dipilih **sekali** di sini: `offerToken` dan harga ikut produk, jadi
/// lapisan pembelian tidak perlu (dan tidak boleh) menebak ulang offer.
/// Harga yang ditampilkan diambil dari fase berbayar pertama, bukan fase trial
/// — kalau tidak, kartu paket akan tampil `Rp0`.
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
    final offers = _subscriptionOffers(entries);

    if (offers == null) {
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
      continue;
    }

    final index = selectOfferIndex(offers);
    final offer = offers[index];
    purchasable[entry.key] = _detailsForOffer(entries, index);
    final pricingPhase = _firstPaidPhase(offer) ?? offer.pricingPhases.first;
    products.add(
      BillingProduct(
        productId: entry.key,
        price: pricingPhase.formattedPrice,
        hasFreeTrial: offers.any(
          (offer) =>
              offer.pricingPhases.any((phase) => phase.priceAmountMicros == 0),
        ),
        offerToken: offer.offerIdToken,
      ),
    );
  }

  return (products: products, purchasable: purchasable);
}
