import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../data/datasources/billing_service.dart';
import '../../domain/entities/billing_product.dart';
import '../../domain/entities/billing_purchase.dart';
import '../../domain/usecases/verify_purchase_use_case.dart';
import 'purchase_state.dart';

/// Satu-satunya pemilik alur pembelian Play Store.
///
/// Cubit berlangganan [BillingService.purchaseStream] sejak dibuat, jadi
/// pembelian yang tertunda dari sesi sebelumnya tetap diproses. Setelah bukti
/// diterima, server yang memverifikasi dan meng-acknowledge; klien hanya
/// menampilkan hasilnya.
@injectable
class PurchaseCubit extends Cubit<PurchaseState> {
  final BillingService _billing;
  final VerifyPurchaseUseCase _verifyPurchase;

  final Map<String, BillingProduct> _products = {};
  StreamSubscription<BillingPurchase>? _updates;

  /// Berapa pembelian `restored` yang diterima selama [restore] berjalan.
  int _restoredSeen = 0;

  /// Verifikasi terakhir yang sedang berjalan; [restore] menunggunya supaya
  /// pemanggil bisa menyegarkan entitlement setelah server selesai menulis.
  Future<void>? _pendingVerify;

  PurchaseCubit(this._billing, this._verifyPurchase)
    : super(const PurchaseState()) {
    _updates = _billing.purchaseStream.listen(_onPurchase);
  }

  Map<String, BillingProduct> get products => Map.unmodifiable(_products);

  BillingProduct? productFor(String? productId) =>
      productId == null ? null : _products[productId];

  /// Memuat harga dan ketersediaan trial dari toko.
  ///
  /// Kegagalan tidak dilaporkan sebagai snackbar: layar tetap menampilkan
  /// katalog dengan harga placeholder, dan kegagalan baru terlihat saat CTA
  /// ditekan.
  Future<void> loadProducts(Iterable<String?> productIds) async {
    final ids = productIds
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    if (ids.isEmpty) return;

    try {
      if (!await _billing.isAvailable()) return;
      await _billing.start();
      final products = await _billing.queryProducts(ids);
      _products
        ..clear()
        ..addEntries(products.map((p) => MapEntry(p.productId, p)));
      if (!isClosed) emit(const PurchaseState());
    } on BillingException {
      // Placeholder sudah terpasang; biarkan.
    }
  }

  /// Meluncurkan pembelian. Diabaikan bila alur lain masih berjalan.
  Future<void> buy(String productId) async {
    if (state.isBusy) return;
    if (!_products.containsKey(productId)) {
      if (!isClosed) {
        emit(const PurchaseState(status: PurchaseStatus.error));
      }
      return;
    }

    emit(const PurchaseState(status: PurchaseStatus.purchasing));
    try {
      final launched = await _billing.buySubscription(productId);
      if (!launched && !isClosed) {
        emit(const PurchaseState(status: PurchaseStatus.error));
      }
    } on BillingException catch (e) {
      if (!isClosed) {
        emit(PurchaseState(status: PurchaseStatus.error, message: e.message));
      }
    }
  }

  /// Memulihkan pembelian lama. Pembelian `restored` datang lewat stream dan
  /// diverifikasi di [._onPurchase].
  Future<void> restore() async {
    if (state.isBusy) return;

    _restoredSeen = 0;
    _pendingVerify = null;
    emit(const PurchaseState(status: PurchaseStatus.loading));
    try {
      // Idempoten: layar Kelola Langganan bisa dibuka tanpa pernah membuka
      // halaman paket, dan event `restored` hanya sampai bila stream aktif.
      await _billing.start();
      await _billing.restorePurchases();
      // Event `restored` dikirim ke stream dalam microtask setelah restore
      // selesai; satu putaran event loop memastikan semuanya sudah sampai
      // sebelum memutuskan hasilnya kosong.
      await Future<void>.delayed(Duration.zero);
    } on BillingException catch (e) {
      if (!isClosed) {
        emit(PurchaseState(status: PurchaseStatus.error, message: e.message));
      }
      return;
    }

    // Tunggu verifikasi agar pemanggil tidak menyegarkan entitlement sebelum
    // server selesai menulis.
    final verification = _pendingVerify;
    if (verification != null) await verification;

    // Event `restored` dikirim ke stream sebelum restore selesai, sehingga
    // hitungan ini sudah terisi saat baris ini tercapai.
    if (isClosed || _restoredSeen > 0) return;
    if (state.status == PurchaseStatus.error) return;
    emit(const PurchaseState(status: PurchaseStatus.restoredNothing));
  }

  void _onPurchase(BillingPurchase purchase) {
    if (isClosed) return;

    switch (purchase.status) {
      case BillingPurchaseStatus.pending:
        emit(const PurchaseState(status: PurchaseStatus.pending));
      case BillingPurchaseStatus.canceled:
        emit(const PurchaseState(status: PurchaseStatus.canceled));
      case BillingPurchaseStatus.error:
        emit(
          PurchaseState(
            status: PurchaseStatus.error,
            message: purchase.errorMessage ?? '',
          ),
        );
      case BillingPurchaseStatus.purchased:
      case BillingPurchaseStatus.restored:
        if (purchase.status == BillingPurchaseStatus.restored) _restoredSeen++;
        final verification = _verify(purchase);
        _pendingVerify = verification;
        unawaited(verification);
    }
  }

  Future<void> _verify(BillingPurchase purchase) async {
    if (purchase.purchaseToken.isEmpty) {
      if (!isClosed) {
        emit(const PurchaseState(status: PurchaseStatus.error));
      }
      return;
    }

    emit(const PurchaseState(status: PurchaseStatus.verifying));
    final result = await _verifyPurchase(
      VerifyPurchaseParams(
        productId: purchase.productId,
        purchaseToken: purchase.purchaseToken,
        transactionId: purchase.purchaseId,
      ),
    );
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        PurchaseState(status: PurchaseStatus.error, message: failure.message),
      ),
      (verified) => emit(
        PurchaseState(
          status: PurchaseStatus.success,
          newlyUnlocked: verified.newlyUnlocked,
          entitlement: verified.entitlement,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _updates?.cancel();
    _updates = null;
    return super.close();
  }
}
