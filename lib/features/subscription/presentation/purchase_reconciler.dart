import 'package:flutter/foundation.dart';

import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../core/usecase/usecase.dart';
import '../../auth/domain/usecases/get_current_user_use_case.dart';
import '../data/datasources/billing_service.dart';
import '../data/datasources/verified_purchase_token_store.dart';
import '../domain/entities/billing_purchase.dart';
import '../domain/entities/entitlement.dart';
import '../domain/usecases/verify_purchase_use_case.dart';

/// Menerapkan entitlement hasil verifikasi pembelian tanpa GET tambahan.
typedef ApplyEntitlement = Future<void> Function(Entitlement entitlement);

/// Penjaga pembelian di level aplikasi, hidup selama sesi login.
///
/// `PurchaseCubit` hanya ada selama halaman paket/kelola terbuka. Tanpa
/// penjaga ini, pembelian yang selesai setelah halaman ditutup tidak pernah
/// dikirim ke server, tidak di-acknowledge, lalu di-refund Play setelah 3 hari.
/// Karena itu [start] dipanggil saat autentikasi (bukan saat paywall dibuka):
/// ia berlangganan `purchaseStream`, memulihkan pembelian yang belum
/// terverifikasi, dan menerapkan entitlement dari jawaban verify.
///
/// Klien tetap **tidak** memanggil `completePurchase`; ack milik server.
@lazySingleton
class PurchaseReconciler {
  final BillingService _billing;
  final VerifyPurchaseUseCase _verifyPurchase;
  final VerifiedPurchaseTokenStore _tokenStore;
  final GetCurrentUserUseCase _getCurrentUser;

  StreamSubscription<BillingPurchase>? _updates;
  ApplyEntitlement? _applyEntitlement;

  /// Dipanggil dengan kode lencana baru setelah verify sukses. Null pada
  /// pemakaian yang tidak ingin menampilkan overlay (mis. test).
  ValueChanged<List<String>>? onNewlyUnlocked;

  /// Token yang verifikasinya masih berjalan. Event ganda (stream + restore)
  /// untuk token yang sama tidak boleh menembak server dua kali.
  final Set<String> _inFlight = {};

  /// Token yang sudah diverifikasi pada sesi ini (dan, bila ada, yang tersimpan
  /// dari sesi sebelumnya untuk pengguna yang sama).
  final Set<String> _verified = {};
  final Set<Future<void>> _pending = {};

  /// Pemilik isi [_verified]; ganti akun memuat daftar pengguna baru.
  String? _userId;

  bool _started = false;
  bool _reconciling = false;

  PurchaseReconciler(
    this._billing,
    this._verifyPurchase,
    this._tokenStore,
    this._getCurrentUser,
  );

  bool get isStarted => _started;

  /// Mulai mendengarkan toko dan langsung rekonsiliasi pembelian tertunda.
  Future<void> start({
    required ApplyEntitlement applyEntitlement,
    ValueChanged<List<String>>? onNewlyUnlocked,
  }) async {
    _applyEntitlement = applyEntitlement;
    this.onNewlyUnlocked = onNewlyUnlocked;

    await _loadVerifiedTokens();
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
    _applyEntitlement = null;
    onNewlyUnlocked = null;
    _verified.clear();
    _userId = null;
    await _updates?.cancel();
    _updates = null;
  }

  /// Isi [_verified] dari penyimpanan milik pengguna yang sedang login.
  ///
  /// Pengguna berbeda memuat daftarnya sendiri, jadi token akun lama tidak
  /// pernah dipakai untuk melewati verifikasi akun baru.
  Future<void> _loadVerifiedTokens() async {
    final result = await _getCurrentUser(const NoParams());
    final userId = result.getOrElse((_) => null)?.id;
    if (userId == null || userId.isEmpty) return;

    if (userId == _userId) return;
    _verified
      ..clear()
      ..addAll(_tokenStore.read(userId));
    _userId = userId;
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
      final verified = result.fold((_) => null, (value) => value);
      if (verified == null) return;

      _verified.add(token);
      final userId = _userId;
      if (userId != null) await _tokenStore.add(userId, token);
      if (verified.newlyUnlocked.isNotEmpty) {
        onNewlyUnlocked?.call(verified.newlyUnlocked);
      }
      await _applyEntitlement?.call(verified.entitlement);
    } finally {
      _inFlight.remove(token);
    }
  }
}
