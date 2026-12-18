import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/billing_product.dart';
import '../../domain/entities/owned_purchase.dart';
import '../../domain/entities/billing_purchase.dart';
import 'billing_product_mapper.dart';

/// Kegagalan lapisan toko yang aman ditampilkan ke pengguna.
class BillingException implements Exception {
  final String message;

  const BillingException(this.message);

  @override
  String toString() => 'BillingException($message)';
}

typedef LaunchPurchase = Future<bool> Function(PurchaseParam param);
typedef QueryProductDetails = Future<ProductDetailsResponse> Function(
  Set<String> productIds,
);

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
  ///
  /// [applicationUserName] adalah ID akun ter-obfuscate yang diikat Play ke
  /// pembelian, sehingga restore bisa menyaring milik akun lain.
  Future<bool> buySubscription(String productId, {String? applicationUserName});

  /// Membeli produk consumable sekali pakai (mis. dukungan Qurafy).
  ///
  /// [applicationUserName] mengikat pembelian ke akun (Play
  /// `obfuscatedAccountId` / iOS `appAccountToken`).
  Future<bool> buyConsumable(String productId, {String? applicationUserName});

  /// Detail produk dukungan (consumable) dari toko, agar harga tampil resmi.
  Future<List<BillingProduct>> querySupportProducts(Set<String> productIds);

  /// Memicu pengiriman pembelian lama ke [purchaseStream] (status `restored`).
  Future<void> restorePurchases();

  /// Pembelian yang masih dimiliki akun Play aktif, beserta tokennya.
  Future<List<OwnedPurchase>> queryOwnedPurchases();

  /// Consume pembelian support di klien setelah verify sukses.
  ///
  /// Server tetap consume sebagai fallback; kegagalan di sini (mis. sudah
  /// consumed) tidak boleh dianggap error.
  Future<bool> consumePurchase(String purchaseToken);

  /// Produk yang dimiliki akun Play aktif saat ini (purchased/pending),
  /// dipakai untuk mencegah dialog mentah "already subscribed" dari Play.
  Future<Set<String>> queryOwnedProductIds();
}

@LazySingleton(as: BillingService)
class PlayBillingService implements BillingService {
  /// Backend meng-acknowledge pembelian lewat Play Developer API, jadi klien
  /// **tidak** memanggil `completePurchase`.
  final InAppPurchase? _inAppPurchase;

  InAppPurchase get _iap => _inAppPurchase ?? InAppPurchase.instance;

  /// Batas peluncuran alur pembelian. Bisa diganti di test supaya
  /// `PurchaseParam` yang dikirim bisa diperiksa tanpa toko.
  final LaunchPurchase? launchPurchase;

  /// Batas kueri katalog, bisa diganti di test tanpa plugin.
  final QueryProductDetails? queryProductDetails;

  /// Override kueri pembelian lama, bisa diganti di test tanpa plugin.
  final Future<Set<String>> Function()? queryOwnedProductIdsOverride;
  final Future<List<OwnedPurchase>> Function()? queryOwnedPurchasesOverride;

  /// Override peluncuran consumable, bisa diganti di test tanpa plugin.
  final LaunchPurchase? launchConsumable;

  /// Override consume, bisa diganti di test tanpa plugin.
  final Future<bool> Function(String token)? consumePurchaseOverride;

  /// Detail pembelian terakhir per token, dibutuhkan untuk consume Android.
  final Map<String, PurchaseDetails> _detailsByToken = {};

  final _controller = StreamController<BillingPurchase>.broadcast();

  /// Detail yang dipakai `launchBillingFlow`, sudah berpasangan dengan offer
  /// yang dipilih saat katalog dimuat.
  final Map<String, ProductDetails> _purchasable = {};
  final Map<String, BillingProduct> _products = {};
  StreamSubscription<List<PurchaseDetails>>? _updates;

  PlayBillingService({
    @ignoreParam InAppPurchase? iap,
    @ignoreParam this.launchPurchase,
    @ignoreParam this.queryProductDetails,
    @ignoreParam this.queryOwnedProductIdsOverride,
    @ignoreParam this.queryOwnedPurchasesOverride,
    @ignoreParam this.launchConsumable,
    @ignoreParam this.consumePurchaseOverride,
  }) : _inAppPurchase = iap;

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
      final response = await (queryProductDetails ?? _iap.queryProductDetails)(
        productIds,
      );
      final catalog = mapBillingCatalog(response);
      _purchasable.addAll(catalog.purchasable);
      _products.addAll({for (final p in catalog.products) p.productId: p});
      return catalog.products;
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  @override
  Future<bool> buySubscription(
    String productId, {
    String? applicationUserName,
  }) async {
    final details = _purchasable[productId];
    if (details == null) {
      throw const BillingException('Produk toko belum dimuat.');
    }
    final offerToken = _products[productId]?.offerToken;

    // Langganan Play wajib membawa `offerToken`; token dipilih sekali saat
    // katalog dimuat dan tidak dihitung ulang di sini.
    final PurchaseParam param = offerToken == null
        ? PurchaseParam(
            productDetails: details,
            applicationUserName: applicationUserName,
          )
        : GooglePlayPurchaseParam(
            productDetails: details,
            offerToken: offerToken,
            applicationUserName: applicationUserName,
          );

    try {
      return await (launchPurchase ?? _buyNonConsumable)(param);
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  Future<bool> _buyNonConsumable(PurchaseParam param) {
    return _iap.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<bool> buyConsumable(
    String productId, {
    String? applicationUserName,
  }) async {
    final details = _purchasable[productId];
    if (details == null) {
      throw const BillingException('Produk toko belum dimuat.');
    }
    final param = PurchaseParam(
      productDetails: details,
      applicationUserName: applicationUserName,
    );
    try {
      return await (launchConsumable ?? _buyConsumable)(param);
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  Future<bool> _buyConsumable(PurchaseParam param) {
    // Jangan consume di klien: server yang memverifikasi lalu meng-consume
    // (backend #66). autoConsume default plugin true, jadi harus dimatikan.
    return _iap.buyConsumable(purchaseParam: param, autoConsume: false);
  }

  @override
  Future<bool> consumePurchase(String purchaseToken) async {
    try {
      final override = consumePurchaseOverride;
      if (override != null) return await override(purchaseToken);
      if (defaultTargetPlatform != TargetPlatform.android) return false;
      final details = _detailsByToken[purchaseToken];
      if (details == null) return false;

      final addition = _iap
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final result = await addition.consumePurchase(details);
      return result.responseCode == BillingResponse.ok;
    } catch (_) {
      // Sudah consumed / billing client tidak siap: server tetap fallback.
      return false;
    }
  }

  @override
  Future<List<BillingProduct>> querySupportProducts(
    Set<String> productIds,
  ) async {
    try {
      final response = await (queryProductDetails ?? _iap.queryProductDetails)(
        productIds,
      );
      final catalog = mapBillingCatalog(response);
      _purchasable.addAll(catalog.purchasable);
      return catalog.products;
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

  @override
  Future<List<OwnedPurchase>> queryOwnedPurchases() async {
    final override = queryOwnedPurchasesOverride;
    if (override != null) return override();
    try {
      final addition = _iap
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final result = await addition.queryPastPurchases();
      final error = result.error;
      if (error != null) throw BillingException(error.message);
      final owned = <OwnedPurchase>[];
      for (final details in result.pastPurchases) {
        if (details.status != PurchaseStatus.purchased &&
            details.status != PurchaseStatus.pending) {
          continue;
        }
        final token = details.verificationData.serverVerificationData;
        if (token.isNotEmpty) _detailsByToken[token] = details;
        owned.add(
          OwnedPurchase(
            productId: details.productID,
            purchaseToken: token,
            isPending: details.status == PurchaseStatus.pending,
          ),
        );
      }
      return owned;
    } on PlatformException catch (e) {
      throw BillingException(e.message ?? e.code);
    }
  }

  @override
  Future<Set<String>> queryOwnedProductIds() async {
    final override = queryOwnedProductIdsOverride;
    if (override != null) return override();
    final owned = await queryOwnedPurchases();
    return {for (final purchase in owned) purchase.productId};
  }

  BillingPurchase _toPurchase(PurchaseDetails details) {
    final googleDetails = details is GooglePlayPurchaseDetails ? details : null;
    final token = details.verificationData.serverVerificationData;
    if (token.isNotEmpty) _detailsByToken[token] = details;
    return BillingPurchase(
      productId: details.productID,
      status: switch (details.status) {
        PurchaseStatus.pending => BillingPurchaseStatus.pending,
        PurchaseStatus.purchased => BillingPurchaseStatus.purchased,
        PurchaseStatus.restored => BillingPurchaseStatus.restored,
        PurchaseStatus.canceled => BillingPurchaseStatus.canceled,
        PurchaseStatus.error => BillingPurchaseStatus.error,
      },
      purchaseToken: token,
      purchaseId: details.purchaseID,
      transactionDate: details.transactionDate,
      obfuscatedAccountId:
          googleDetails?.billingClientPurchase.obfuscatedAccountId,
      errorMessage: details.error?.message,
    );
  }
}
