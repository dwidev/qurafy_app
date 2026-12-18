import 'dart:async';

import 'package:qurafy_app/features/subscription/data/datasources/billing_service.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_product.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/owned_purchase.dart';

/// Toko palsu: tidak ada SDK, tidak ada jaringan.
class FakeBillingService implements BillingService {
  final _controller = StreamController<BillingPurchase>.broadcast();

  bool available = true;
  bool startCalled = false;

  List<BillingProduct> products = const [];
  final List<String> buyCalls = [];
  final List<String?> buyApplicationUserNames = [];
  final List<String?> consumableApplicationUserNames = [];

  Object? buyError;
  Object? restoreError;

  int restoreCalls = 0;

  /// Pembelian yang dikirim ke stream saat `restorePurchases` dipanggil.
  List<BillingPurchase> restoredPurchases = const [];

  /// Produk yang dianggap dimiliki akun Play aktif.
  Set<String> ownedProductIds = const {};
  List<OwnedPurchase> ownedPurchases = const [];
  Object? ownedQueryError;

  /// Katalog produk dukungan (consumable) dan error kuerinya.
  List<BillingProduct> supportProducts = const [];
  Object? supportProductsError;

  final List<String> consumableCalls = [];
  Object? consumableError;
  bool consumableResult = true;
  final List<bool> consumableResultQueue = [];

  final List<String> consumedTokens = [];
  Object? consumeError;
  bool consumeResult = true;

  @override
  Stream<BillingPurchase> get purchaseStream => _controller.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> start() async {
    startCalled = true;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<List<BillingProduct>> queryProducts(Set<String> productIds) async =>
      products.where((p) => productIds.contains(p.productId)).toList();

  @override
  Future<bool> buySubscription(
    String productId, {
    String? applicationUserName,
  }) async {
    buyCalls.add(productId);
    buyApplicationUserNames.add(applicationUserName);
    final error = buyError;
    if (error != null) throw error;
    return true;
  }

  @override
  Future<bool> buyConsumable(
    String productId, {
    String? applicationUserName,
  }) async {
    consumableCalls.add(productId);
    consumableApplicationUserNames.add(applicationUserName);
    final error = consumableError;
    if (error != null) throw error;
    if (consumableResultQueue.isNotEmpty) {
      return consumableResultQueue.removeAt(0);
    }
    return consumableResult;
  }

  @override
  Future<List<OwnedPurchase>> queryOwnedPurchases() async {
    final error = ownedQueryError;
    if (error != null) throw error;
    return ownedPurchases;
  }

  @override
  Future<bool> consumePurchase(String purchaseToken) async {
    consumedTokens.add(purchaseToken);
    final error = consumeError;
    if (error != null) throw error;
    return consumeResult;
  }

  @override
  Future<List<BillingProduct>> querySupportProducts(
    Set<String> productIds,
  ) async {
    final error = supportProductsError;
    if (error != null) throw error;
    return supportProducts
        .where((product) => productIds.contains(product.productId))
        .toList();
  }

  @override
  Future<Set<String>> queryOwnedProductIds() async {
    final error = ownedQueryError;
    if (error != null) throw error;
    return ownedProductIds;
  }

  @override
  Future<void> restorePurchases() async {
    restoreCalls++;
    final error = restoreError;
    if (error != null) throw error;
    for (final purchase in restoredPurchases) {
      _controller.add(purchase);
    }
  }

  void emit(BillingPurchase purchase) => _controller.add(purchase);

  Future<void> dispose() => _controller.close();
}
