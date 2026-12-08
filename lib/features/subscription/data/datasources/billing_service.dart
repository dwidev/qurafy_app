import 'dart:async';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/billing_product.dart';
import '../../domain/entities/billing_purchase.dart';
import 'billing_product_mapper.dart';

/// Kegagalan lapisan toko yang aman ditampilkan ke pengguna.
class BillingException implements Exception {
  final String message;

  const BillingException(this.message);

  @override
  String toString() => 'BillingException($message)';
}

/// Abstraksi Google Play Billing / StoreKit.
///
/// Interface ini sengaja tidak membawa tipe SDK supaya cubit dan widget tetap
/// bisa diuji tanpa toko sungguhan.
abstract class BillingService {
  Future<bool> isAvailable();

  /// Mulai meneruskan event toko ke [purchaseStream].
  Future<void> start();

  Future<void> stop();

  Stream<BillingPurchase> get purchaseStream;

  Future<List<BillingProduct>> queryProducts(Set<String> productIds);

  /// Meluncurkan alur pembelian. `false` bila toko menolak membuka alur.
  ///
  /// Offer trial dipilih di lapisan ini (lihat [selectPurchaseDetails]);
  /// pemanggil tidak perlu tahu `offerToken`.
  Future<bool> buySubscription(String productId);

  /// Memicu pengiriman pembelian lama ke [purchaseStream] (status `restored`).
  Future<void> restorePurchases();
}

@LazySingleton(as: BillingService)
class PlayBillingService implements BillingService {
  /// Backend meng-acknowledge pembelian lewat Play Developer API, jadi klien
  /// **tidak** memanggil `completePurchase`.
  final InAppPurchase _iap = InAppPurchase.instance;

  final _controller = StreamController<BillingPurchase>.broadcast();
  final Map<String, ProductDetails> _purchasable = {};
  StreamSubscription<List<PurchaseDetails>>? _updates;

  @override
  Stream<BillingPurchase> get purchaseStream => _controller.stream;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _iap.isAvailable();
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  @override
  Future<void> start() async {
    _updates ??= _iap.purchaseStream.listen(
      (purchases) {
        for (final purchase in purchases) {
          _controller.add(_toPurchase(purchase));
        }
      },
      onError: (Object error) {
        _controller.add(
          BillingPurchase(
            productId: '',
            status: BillingPurchaseStatus.error,
            purchaseToken: '',
            errorMessage: '$error',
          ),
        );
      },
    );
  }

  @override
  Future<void> stop() async {
    await _updates?.cancel();
    _updates = null;
  }

  @override
  Future<List<BillingProduct>> queryProducts(Set<String> productIds) async {
    try {
      final response = await _iap.queryProductDetails(productIds);
      final catalog = mapBillingCatalog(response);
      _purchasable.addAll(catalog.purchasable);
      return catalog.products;
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  @override
  Future<bool> buySubscription(String productId) async {
    final details = _purchasable[productId];
    if (details == null) {
      throw const BillingException('Produk toko belum dimuat.');
    }
    try {
      return await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      );
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  @override
  Future<void> restorePurchases() async {
    try {
      await _iap.restorePurchases();
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    } on InAppPurchaseException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  BillingPurchase _toPurchase(PurchaseDetails details) {
    return BillingPurchase(
      productId: details.productID,
      status: switch (details.status) {
        PurchaseStatus.pending => BillingPurchaseStatus.pending,
        PurchaseStatus.purchased => BillingPurchaseStatus.purchased,
        PurchaseStatus.restored => BillingPurchaseStatus.restored,
        PurchaseStatus.canceled => BillingPurchaseStatus.canceled,
        PurchaseStatus.error => BillingPurchaseStatus.error,
      },
      purchaseToken: details.verificationData.serverVerificationData,
      purchaseId: details.purchaseID,
      errorMessage: details.error?.message,
    );
  }
}
