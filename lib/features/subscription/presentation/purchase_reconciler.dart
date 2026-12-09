import 'package:flutter/foundation.dart';

import 'dart:async';

import 'package:injectable/injectable.dart';

import '../data/datasources/billing_service.dart';
import '../domain/entities/billing_purchase.dart';
import '../domain/usecases/verify_purchase_use_case.dart';

/// Menyegarkan status Pro setelah server menerima bukti pembelian.
typedef RefreshEntitlement = Future<void> Function();

/// Penjaga pembelian di level aplikasi, hidup selama sesi login.
///
/// `PurchaseCubit` hanya ada selama halaman paket/kelola terbuka. Tanpa
/// penjaga ini, pembelian yang selesai setelah halaman ditutup tidak pernah
/// dikirim ke server, tidak di-acknowledge, lalu di-refund Play setelah 3 hari.
/// Karena itu [start] dipanggil saat autentikasi (bukan saat paywall dibuka):
/// ia berlangganan `purchaseStream`, memulihkan pembelian yang belum
/// terverifikasi, dan menyegarkan entitlement setelah server menjawab.
///
/// Klien tetap **tidak** memanggil `completePurchase`; ack milik server.
@lazySingleton
class PurchaseReconciler {
  final BillingService _billing;
  final VerifyPurchaseUseCase _verifyPurchase;

  StreamSubscription<BillingPurchase>? _updates;
  RefreshEntitlement? _refreshEntitlement;

  /// Dipanggil dengan kode lencana baru setelah verify sukses. Null pada
  /// pemakaian yang tidak ingin menampilkan overlay (mis. test).
  ValueChanged<List<String>>? onNewlyUnlocked;

  /// Token yang verifikasinya masih berjalan. Event ganda (stream + restore)
  /// untuk token yang sama tidak boleh menembak server dua kali.
  final Set<String> _inFlight = {};

  /// Token yang sudah diverifikasi pada sesi ini, supaya resume berulang tidak
  /// mengirim bukti yang sama terus-menerus (server tetap idempoten).
  final Set<String> _verified = {};
  final Set<Future<void>> _pending = {};

  bool _started = false;
  bool _reconciling = false;

  PurchaseReconciler(this._billing, this._verifyPurchase);

  bool get isStarted => _started;

  /// Mulai mendengarkan toko dan langsung rekonsiliasi pembelian tertunda.
  Future<void> start({
    required RefreshEntitlement refreshEntitlement,
    ValueChanged<List<String>>? onNewlyUnlocked,
  }) async {
    _refreshEntitlement = refreshEntitlement;
    this.onNewlyUnlocked = onNewlyUnlocked;
    if (_started) return;

    _started = true;
    _updates ??= _billing.purchaseStream.listen(_onPurchase);
    try {
      await _billing.start();
    } on BillingException {
      // Toko tidak tersedia (mis. belum login ke Play). Percobaan berikutnya
      // terjadi saat app kembali ke depan.
      return;
    }
    await _reconcile();
  }

  /// App kembali ke depan: cocokkan lagi pembelian yang belum terverifikasi.
  Future<void> onResume() async {
    if (!_started) return;
    await _reconcile();
  }

  /// Logout: berhenti mendengarkan sampai sesi berikutnya login.
  Future<void> stop() async {
    _started = false;
    _refreshEntitlement = null;
    onNewlyUnlocked = null;
    _verified.clear();
    await _updates?.cancel();
    _updates = null;
  }

  Future<void> _reconcile() async {
    if (_reconciling) return;
    _reconciling = true;
    try {
      await _billing.start();
      await _billing.restorePurchases();
      // Event `restored` bisa masih berjalan; tunggu agar pemanggil tahu
      // verifikasi sudah selesai.
      await Future.wait(_pending.toList());
    } on BillingException {
      // Offline / toko belum siap: ulangi pada resume berikutnya.
    } finally {
      _reconciling = false;
    }
  }

  void _onPurchase(BillingPurchase purchase) {
    if (purchase.status != BillingPurchaseStatus.purchased &&
        purchase.status != BillingPurchaseStatus.restored) {
      return;
    }
    final verification = _verify(purchase);
    _pending.add(verification);
    unawaited(verification.whenComplete(() => _pending.remove(verification)));
  }

  Future<void> _verify(BillingPurchase purchase) async {
    final token = purchase.purchaseToken;
    if (token.isEmpty || _verified.contains(token)) return;
    if (!_inFlight.add(token)) return;

    try {
      final result = await _verifyPurchase(
        VerifyPurchaseParams(
          productId: purchase.productId,
          purchaseToken: token,
          transactionId: purchase.purchaseId,
        ),
      );
      final verified = result.fold((_) => false, (_) => true);
      if (!verified) return;
      _verified.add(token);
      result.fold((_) {}, (value) {
        if (value.newlyUnlocked.isNotEmpty) {
          onNewlyUnlocked?.call(value.newlyUnlocked);
        }
      });
      await _refreshEntitlement?.call();
    } finally {
      _inFlight.remove(token);
    }
  }
}
