import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/obfuscated_account_id.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../../data/datasources/billing_service.dart';
import '../../domain/entities/billing_product.dart';
import '../../domain/entities/billing_purchase.dart';
import '../purchase_reconciler.dart';
import 'purchase_state.dart';

/// Tampilan alur pembelian Play Store untuk halaman paket/kelola.
///
/// Cubit **tidak** memverifikasi sendiri: verifikasi milik
/// [PurchaseReconciler] agar satu event toko tidak menjadi dua POST. Cubit
/// berlangganan stream toko untuk status antara (pending/canceled/error) dan
/// stream hasil reconciler untuk success/error.
@injectable
class PurchaseCubit extends Cubit<PurchaseState> {
  final BillingService _billing;
  final PurchaseReconciler _reconciler;
  final GetCurrentUserUseCase _getCurrentUser;

  final Map<String, BillingProduct> _products = {};
  StreamSubscription<BillingPurchase>? _updates;
  StreamSubscription<PurchaseVerificationEvent>? _results;

  /// Berapa pembelian `restored` yang diterima selama [restore] berjalan.
  int _restoredSeen = 0;

  /// Token yang event-nya sudah terlihat dan masih menunggu hasil reconciler.
  final Set<String> _awaiting = {};

  /// Diselesaikan saat semua [_awaiting] mendapat hasil.
  Completer<void>? _pendingVerify;

  /// Produk yang dimiliki akun Play aktif pada sesi ini. Null = belum dicek.
  Set<String>? _ownedProductIds;

  PurchaseCubit(this._billing, this._reconciler, this._getCurrentUser)
    : super(const PurchaseState()) {
    _updates = _billing.purchaseStream.listen(_onPurchase);
    _results = _reconciler.verificationResults.listen(_onVerification);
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
      // Segarkan daftar kepemilikan saat halaman dibuka, tanpa menahan render.
      _ownedProductIds = null;
      unawaited(_prefetchOwnedProductIds());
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
      if (_isSubscriptionProduct(productId)) {
        final owned = await _ownedProductIdsOrNull();
        if (owned?.contains(productId) ?? false) {
          if (!isClosed) {
            emit(
              PurchaseState(
                status: PurchaseStatus.alreadyOwned,
                alreadyOwnedProductId: productId,
              ),
            );
          }
          return;
        }
      }

      // Ikat pembelian ke akun Qurafy lewat hash, bukan user id asli. Server
      // memakai obfuscatedAccountId (Play) / appAccountToken UUID (iOS) ini
      // untuk mengenali pemilik saat restore dan verifikasi.
      final applicationUserName = await _applicationUserName();
      final launched = await _billing.buySubscription(
        productId,
        applicationUserName: applicationUserName,
      );
      if (!launched && !isClosed) {
        emit(const PurchaseState(status: PurchaseStatus.error));
      }
    } on BillingException catch (e) {
      if (!isClosed) {
        emit(PurchaseState(status: PurchaseStatus.error, message: e.message));
      }
    }
  }

  Future<String?> _applicationUserName() async {
    final userId = (await _getCurrentUser(const NoParams()))
        .getOrElse((_) => null)
        ?.id;
    return (userId == null || userId.isEmpty)
        ? null
        : purchaseApplicationUserNameFor(userId);
  }

  /// Membeli produk consumable (dukungan Qurafy). Tidak melewati gate
  /// kepemilikan langganan karena produk ini memang bisa dibeli berulang.
  ///
  /// Sebelum launch, sisa owned dibersihkan lewat queryPastPurchases (verify +
  /// consume). Bila Play tetap menolak karena owned, bersihkan sekali lagi dan
  /// coba launch sekali lagi sebelum menampilkan error.
  Future<void> buyConsumable(String productId) async {
    if (state.isBusy) return;
    emit(const PurchaseState(status: PurchaseStatus.purchasing));
    final applicationUserName = await _applicationUserName();

    try {
      await _reconciler.clearOwnedSupportPurchases();
      if (await _billing.buyConsumable(
        productId,
        applicationUserName: applicationUserName,
      )) {
        return;
      }

      await _reconciler.clearOwnedSupportPurchases();
      if (await _billing.buyConsumable(
        productId,
        applicationUserName: applicationUserName,
      )) {
        return;
      }
      if (!isClosed) emit(const PurchaseState(status: PurchaseStatus.error));
    } on BillingException catch (e) {
      final alreadyOwned = e.message.toLowerCase().contains('already');
      if (alreadyOwned) {
        try {
          await _reconciler.clearOwnedSupportPurchases();
          if (await _billing.buyConsumable(
            productId,
            applicationUserName: applicationUserName,
          )) {
            return;
          }
        } on BillingException {
          // Jatuh ke error di bawah.
        }
      }
      if (!isClosed) {
        emit(PurchaseState(status: PurchaseStatus.error, message: e.message));
      }
    }
  }

  /// Memulihkan pembelian lama. Event `restored` sampai lewat stream dan
  /// diverifikasi oleh [PurchaseReconciler]; cubit hanya menunggu hasilnya.
  Future<void> restore() async {
    if (state.isBusy) return;

    _restoredSeen = 0;
    _awaiting.clear();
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

    // Tunggu hasil reconciler supaya pemanggil tidak melihat state setengah
    // jadi saat server masih memverifikasi.
    final verification = _pendingVerify;
    if (verification != null) await verification.future;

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
        if (purchase.purchaseToken.isEmpty) {
          emit(const PurchaseState(status: PurchaseStatus.error));
          return;
        }
        _awaiting.add(purchase.purchaseToken);
        _pendingVerify ??= Completer<void>();
        emit(const PurchaseState(status: PurchaseStatus.verifying));
    }
  }

  /// Cek hanya relevan untuk langganan; produk lifetime/non-konsumabel tidak
  /// boleh diblokir oleh daftar pembelian lama Play.
  bool _isSubscriptionProduct(String productId) =>
      productId.endsWith('_monthly') || productId.endsWith('_yearly');

  Future<void> _prefetchOwnedProductIds() async {
    try {
      _ownedProductIds = await _billing.queryOwnedProductIds();
    } on BillingException {
      // Cek gagal bukan alasan memblokir pembelian; biarkan null.
    }
  }

  /// Null berarti cek gagal -> pembelian tetap dilanjutkan seperti sebelumnya.
  Future<Set<String>?> _ownedProductIdsOrNull() async {
    final cached = _ownedProductIds;
    if (cached != null) return cached;
    try {
      final owned = await _billing.queryOwnedProductIds();
      _ownedProductIds = owned;
      return owned;
    } on BillingException {
      return null;
    }
  }

  void _onVerification(PurchaseVerificationEvent event) {
    if (isClosed) return;
    if (event.isVerified) _ownedProductIds = null;
    // Hasil untuk pembelian yang bukan bagian dari alur layar ini (mis.
    // rekonsiliasi saat halaman baru dibuka) tidak mengubah state.
    if (!_awaiting.remove(event.purchaseToken)) return;

    if (event.isFailed) {
      emit(
        PurchaseState(
          status: PurchaseStatus.error,
          message: event.errorMessage ?? '',
        ),
      );
    } else {
      emit(
        PurchaseState(
          status: PurchaseStatus.success,
          entitlement: event.entitlement,
          newlyUnlocked: event.newlyUnlocked,
        ),
      );
    }
    _completePending();
  }

  void _completePending() {
    if (_awaiting.isNotEmpty) return;
    final pending = _pendingVerify;
    _pendingVerify = null;
    if (pending != null && !pending.isCompleted) pending.complete();
  }

  @override
  Future<void> close() async {
    await _updates?.cancel();
    _updates = null;
    await _results?.cancel();
    _results = null;
    final pending = _pendingVerify;
    _pendingVerify = null;
    if (pending != null && !pending.isCompleted) pending.complete();
    return super.close();
  }
}
