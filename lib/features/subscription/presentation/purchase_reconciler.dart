import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../core/network/error/exceptions.dart';
import '../../../core/utils/obfuscated_account_id.dart';
import '../../../core/usecase/usecase.dart';
import '../../auth/domain/usecases/get_current_user_use_case.dart';
import '../data/datasources/billing_service.dart';
import '../data/datasources/verified_purchase_token_store.dart';
import '../domain/entities/billing_purchase.dart';
import '../domain/entities/owned_purchase.dart';
import '../domain/entities/entitlement.dart';
import '../domain/usecases/verify_purchase_use_case.dart';

/// Menerapkan entitlement hasil verifikasi pembelian tanpa GET tambahan.
typedef ApplyEntitlement = Future<void> Function(Entitlement entitlement);

/// Sumber waktu, bisa diganti test.
typedef NowProvider = DateTime Function();

/// Hasil satu pembelian yang diproses [PurchaseReconciler], untuk UI.
///
/// `skipped` berarti token sudah pernah terverifikasi (atau sudah tidak aktif),
/// jadi tidak ada request; UI cukup menutup alur tanpa menerapkan apa pun.
class PurchaseVerificationEvent {
  final String productId;
  final String purchaseToken;
  final Entitlement? entitlement;
  final List<String> newlyUnlocked;
  final String? errorMessage;

  const PurchaseVerificationEvent({
    required this.productId,
    required this.purchaseToken,
    this.entitlement,
    this.newlyUnlocked = const [],
    this.errorMessage,
  });

  bool get isVerified => entitlement != null;
  bool get isFailed => errorMessage != null;
  bool get isSkipped => entitlement == null && errorMessage == null;
}

/// Penjaga pembelian di level aplikasi, hidup selama sesi login.
///
/// Ini **satu-satunya** pemilik verifikasi: `PurchaseCubit` hanya menampilkan
/// status dan hasil dari [verificationResults]. Tanpa satu pemilik, event toko
/// yang sama bisa diverifikasi oleh beberapa listener (stream-nya broadcast).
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

  /// Jendela pengumpulan event sebelum memilih pembelian terbaru per produk.
  /// Toko bisa mengirim beberapa entri (token lama + baru) dalam satu batch.
  final Duration coalesceWindow;
  final NowProvider clock;

  StreamSubscription<BillingPurchase>? _updates;
  ApplyEntitlement? _applyEntitlement;

  /// Dipanggil dengan kode lencana baru setelah verify sukses, dan ditunggu
  /// sampai overlay ditutup + di-ack (dengan timeout di sisi pemanggil).
  /// Null pada pemakaian yang tidak ingin menampilkan overlay (mis. test).
  Future<void> Function(List<String> codes)? onNewlyUnlocked;

  /// Gate restore otomatis. Null = selalu restore (perilaku lama).
  ///
  /// Dievaluasi di setiap rekonsiliasi, bukan hanya saat start: entitlement
  /// bisa belum termuat saat start, dan restore boleh menyusul pada pemicu
  /// berikutnya setelah status tersedia.
  bool Function()? shouldRestorePurchases;

  final StreamController<PurchaseVerificationEvent> _results =
      StreamController<PurchaseVerificationEvent>.broadcast();

  /// Hasil tiap pembelian yang diproses. Satu-satunya sumber untuk UI.
  Stream<PurchaseVerificationEvent> get verificationResults => _results.stream;

  /// Token yang verifikasinya masih berjalan. Event ganda (stream + restore)
  /// untuk token yang sama tidak boleh menembak server dua kali.
  final Set<String> _inFlight = {};

  /// Token yang sudah diverifikasi pada sesi ini (dan, bila ada, yang tersimpan
  /// dari sesi sebelumnya untuk pengguna yang sama).
  final Set<String> _verifiedTokens = {};

  /// Kunci `productId|token|transactionDate` yang sudah diverifikasi.
  final Set<String> _verifiedKeys = {};

  /// Token milik akun lain yang ditolak server (`PURCHASE_ALREADY_LINKED`).
  /// Hanya di memori: saat logout daftar dikosongkan supaya pemilik aslinya
  /// bisa memverifikasinya lagi. Selama sesi ini token tidak dikirim ulang.
  final Set<String> _foreignTokens = {};

  /// Pembelian terbaru yang menunggu jendela pengumpulan per produk.
  final Map<String, BillingPurchase> _staged = {};

  /// Waktu transaksi terbaru yang sudah diproses per produk. Entri yang lebih
  /// lama dari ini tidak diverifikasi (mis. langganan uji yang sudah renewal).
  final Map<String, int> _latestStamp = {};

  final Set<Future<void>> _pending = {};

  /// Pemilik isi [_verifiedTokens]; ganti akun memuat daftar pengguna baru.
  String? _userId;

  /// Hash akun aktif, dicocokkan dengan `obfuscatedAccountId` pembelian lama.
  String? _activeAccountId;

  bool _started = false;
  bool _reconciling = false;
  Future<void>? _starting;
  Timer? _flushTimer;
  DateTime? _lastReconcileAt;

  /// Jarak minimal antar rekonsiliasi saat app kembali ke depan. Start dan
  /// resume yang beruntun tidak boleh memicu restore dua kali.
  static const resumeRefreshInterval = Duration(seconds: 30);

  PurchaseReconciler(
    this._billing,
    this._verifyPurchase,
    this._tokenStore,
    this._getCurrentUser, {
    @ignoreParam this.coalesceWindow = const Duration(milliseconds: 300),
    @ignoreParam NowProvider? clock,
  }) : clock = clock ?? DateTime.now;

  bool get isStarted => _started;

  /// Mulai mendengarkan toko dan langsung rekonsiliasi pembelian tertunda.
  ///
  /// Aman dipanggil berkali-kali: pemanggil berikutnya menunggu proses start
  /// yang sedang berjalan, bukan memulai rekonsiliasi baru.
  Future<void> start({
    required ApplyEntitlement applyEntitlement,
    Future<void> Function(List<String> codes)? onNewlyUnlocked,
    bool Function()? shouldRestorePurchases,
  }) {
    _applyEntitlement = applyEntitlement;
    this.onNewlyUnlocked = onNewlyUnlocked;
    this.shouldRestorePurchases = shouldRestorePurchases;
    if (_started) return Future.value();
    return _starting ??= _startOnce().whenComplete(() => _starting = null);
  }

  Future<void> _startOnce() async {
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
  ///
  /// Dibatasi [resumeRefreshInterval] supaya start yang langsung disusul
  /// resume tidak memicu restore kedua.
  /// Membersihkan sisa pembelian dukungan yang masih owned di Play.
  ///
  /// Berdiri sendiri lewat `queryPastPurchases` (restore Android bisa no-op
  /// untuk consumable). Verify tetap dijalankan (idempoten) lalu consume
  /// di klien; consume tidak pernah dilewati cache `_verifiedTokens` karena
  /// itu aksi toko, bukan bagian verifikasi.
  Future<void> clearOwnedSupportPurchases() async {
    if (!_started) return;
    await _loadVerifiedTokens();

    List<OwnedPurchase> owned;
    try {
      owned = await _billing.queryOwnedPurchases();
    } on BillingException {
      return;
    }

    // Pending belum lunas: verify/consume akan ditolak Play dan bisa memberi
    // badge untuk pembayaran yang belum settle. Tunggu event purchased.
    for (final item in owned.where(
      (entry) => entry.isSupportContribution && !entry.isPending,
    )) {
      final token = item.purchaseToken;
      if (token.isEmpty) continue;
      debugPrint('[support] owned ${item.productId} token=${_logToken(token)}');

      var verified = false;
      try {
        final result = await _verifyPurchase(
          VerifyPurchaseParams(productId: item.productId, purchaseToken: token),
        );
        verified = result.fold(
          (failure) {
            debugPrint(
              '[support] verify gagal ${failure.code ?? '-'}: ${failure.message}',
            );
            return false;
          },
          (_) {
            debugPrint('[support] verify ok ${item.productId}');
            return true;
          },
        );
      } catch (error) {
        debugPrint('[support] verify error: $error');
      }
      if (!verified) continue;

      final consumed = await _billing.consumePurchase(token);
      if (!consumed) {
        debugPrint('[support] consume gagal ${_logToken(token)}');
        continue;
      }
      debugPrint('[support] consumed ${item.productId}');
      await _forgetVerifiedToken(token);
    }
  }

  Future<void> _forgetVerifiedToken(String token) async {
    _verifiedTokens.remove(token);
    _verifiedKeys.removeWhere((key) => key.contains('|$token|'));
    final userId = _userId;
    if (userId != null) await _tokenStore.remove(userId, token);
  }

  String _logToken(String token) =>
      token.length <= 8 ? token : token.substring(0, 8);

  Future<void> onResume() async {
    if (!_started) return;
    final last = _lastReconcileAt;
    if (last != null && clock().difference(last) < resumeRefreshInterval) {
      return;
    }
    await _reconcile();
  }

  /// Logout: berhenti mendengarkan sampai sesi berikutnya login.
  Future<void> stop() async {
    _started = false;
    _applyEntitlement = null;
    onNewlyUnlocked = null;
    _flushTimer?.cancel();
    _flushTimer = null;
    _staged.clear();
    _latestStamp.clear();
    _verifiedTokens.clear();
    _verifiedKeys.clear();
    _foreignTokens.clear();
    _userId = null;
    _lastReconcileAt = null;
    await _updates?.cancel();
    _updates = null;
  }

  /// Menutup stream hasil. Hanya dipakai test; singleton hidup selama app.
  @visibleForTesting
  Future<void> dispose() async {
    await stop();
    await _results.close();
  }

  /// Isi [_verifiedTokens] dari penyimpanan milik pengguna yang sedang login.
  ///
  /// Pengguna berbeda memuat daftarnya sendiri, jadi token akun lama tidak
  /// pernah dipakai untuk melewati verifikasi akun baru.
  Future<void> _loadVerifiedTokens() async {
    final result = await _getCurrentUser(const NoParams());
    final userId = result.getOrElse((_) => null)?.id;
    if (userId == null || userId.isEmpty) return;

    if (userId == _userId) return;
    _verifiedTokens
      ..clear()
      ..addAll(_tokenStore.read(userId));
    _userId = userId;
    _activeAccountId = obfuscatedAccountIdFor(userId);
  }

  Future<void> _reconcile() async {
    if (_reconciling) return;
    _reconciling = true;
    _lastReconcileAt = clock();
    try {
      await _billing.start();
      // Tanpa riwayat pembelian menurut server, restore hanya menghasilkan
      // token asing yang ditolak /verify. Bila entitlement belum termuat,
      // gate mengembalikan false (default aman) dan restore dicoba lagi pada
      // rekonsiliasi berikutnya setelah status tersedia.
      if (shouldRestorePurchases?.call() ?? true) {
        await _billing.restorePurchases();
        // Event `restored` sudah terkumpul; jangan tunggu jendela pengumpulan.
        _flushStaged();
      }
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

    final token = purchase.purchaseToken;
    if (token.isEmpty) {
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
          errorMessage: '',
        ),
      );
      return;
    }

    // Pembelian `restored` bisa berasal dari akun Google lain di perangkat
    // yang sama. Bila Play menyertakan obfuscatedAccountId dan tidak cocok
    // dengan akun aktif, jangan verifikasi sama sekali. Null dibiarkan lewat
    // karena pembelian lama belum membawa accountId; server tetap penentu
    // lewat guard 409. `purchased` di sesi berjalan selalu milik akun aktif,
    // jadi tidak disaring di sini.
    final purchaseAccountId = purchase.obfuscatedAccountId;
    if (purchase.status == BillingPurchaseStatus.restored &&
        purchaseAccountId != null &&
        _activeAccountId != null &&
        purchaseAccountId != _activeAccountId) {
      _foreignTokens.add(token);
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
        ),
      );
      return;
    }

    if (_foreignTokens.contains(token)) {
      // Sudah ditolak server sebagai milik akun lain; jangan kirim berulang.
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
        ),
      );
      return;
    }

    if (_verifiedTokens.contains(token) ||
        _verifiedKeys.contains(_keyOf(purchase))) {
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
        ),
      );
      return;
    }

    final stamp = _stampOf(purchase);
    final latest = _latestStamp[purchase.productId];
    if (latest != null && stamp < latest) {
      // Lebih lama dari pembelian yang sudah diproses: bukan yang aktif.
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
        ),
      );
      return;
    }
    _latestStamp[purchase.productId] = stamp;

    final staged = _staged[purchase.productId];
    if (staged != null && _stampOf(staged) > stamp) return;
    if (staged != null) {
      // Digantikan yang lebih baru: beri tahu UI supaya tidak menunggu.
      _emit(
        PurchaseVerificationEvent(
          productId: staged.productId,
          purchaseToken: staged.purchaseToken,
        ),
      );
    }
    _staged[purchase.productId] = purchase;
    _scheduleFlush();
  }

  void _scheduleFlush() {
    _flushTimer ??= Timer(coalesceWindow, _flushStaged);
  }

  void _flushStaged() {
    _flushTimer?.cancel();
    _flushTimer = null;
    final purchases = _staged.values.toList();
    _staged.clear();
    for (final purchase in purchases) {
      final verification = _verify(purchase);
      _pending.add(verification);
      unawaited(verification.whenComplete(() => _pending.remove(verification)));
    }
  }

  Future<void> _verify(BillingPurchase purchase) async {
    final token = purchase.purchaseToken;
    final key = _keyOf(purchase);

    if (_foreignTokens.contains(token) ||
        _verifiedTokens.contains(token) ||
        _verifiedKeys.contains(key)) {
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
        ),
      );
      return;
    }
    if (!_inFlight.add(token)) return;

    try {
      final result = await _verifyPurchase(
        VerifyPurchaseParams(
          productId: purchase.productId,
          purchaseToken: token,
          transactionId: purchase.purchaseId,
        ),
      );
      String? failureCode;
      var failureMessage = '';
      final verified = result.fold((failure) {
        failureCode = failure.code;
        failureMessage = failure.message;
        return null;
      }, (value) => value);
      if (verified == null) {
        if (failureCode == 'PURCHASE_ALREADY_LINKED') {
          // Token milik akun Google lain di perangkat ini. Bukan kegagalan
          // pengguna: tanpa error, tanpa entitlement, dan tidak dikirim ulang
          // pada sesi ini.
          _foreignTokens.add(token);
          _emit(
            PurchaseVerificationEvent(
              productId: purchase.productId,
              purchaseToken: token,
            ),
          );
          return;
        }
        _emit(
          PurchaseVerificationEvent(
            productId: purchase.productId,
            purchaseToken: token,
            errorMessage: failureMessage,
          ),
        );
        return;
      }

      _verifiedTokens.add(token);
      _verifiedKeys.add(key);
      if (purchase.isSupportContribution) {
        // Verify sudah sukses (server sempat GET produk), baru sekarang
        // consume di klien supaya dukungan bisa dibeli ulang. Server tetap
        // consume sebagai fallback; kegagalan consume tidak boleh menggagalkan
        // verifikasi yang sudah sukses.
        try {
          await _billing.consumePurchase(token);
        } catch (_) {
          // already consumed / client tidak siap: server menangani.
        }
      }
      final userId = _userId;
      if (userId != null) await _tokenStore.add(userId, token);
      final codes = verified.newlyUnlocked;
      // Tunggu overlay selesai (present + ack) sebelum melaporkan sukses ke
      // UI, supaya navigasi setelah pembelian tidak menutup overlay.
      if (codes.isNotEmpty) {
        await onNewlyUnlocked?.call(codes);
      }
      await _applyEntitlement?.call(verified.entitlement);
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
          entitlement: verified.entitlement,
          newlyUnlocked: codes,
        ),
      );
    } on ServerException catch (error) {
      if (error.code == 'PURCHASE_ALREADY_LINKED') {
        // Token milik akun Google lain di perangkat ini. Bukan kegagalan
        // pengguna, jadi jangan tampilkan error atau menyentuh entitlement.
        _foreignTokens.add(token);
        _emit(
          PurchaseVerificationEvent(
            productId: purchase.productId,
            purchaseToken: token,
          ),
        );
        return;
      }
      // Jaringan/ServerException lain: token tidak ditandai, fetch berikutnya
      // coba lagi.
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
          errorMessage: error.message,
        ),
      );
    } catch (error) {
      _emit(
        PurchaseVerificationEvent(
          productId: purchase.productId,
          purchaseToken: token,
          errorMessage: null,
        ),
      );
    } finally {
      _inFlight.remove(token);
    }
  }

  void _emit(PurchaseVerificationEvent event) {
    if (_results.isClosed) return;
    _results.add(event);
  }

  String _keyOf(BillingPurchase purchase) =>
      '${purchase.productId}|${purchase.purchaseToken}|'
      '${purchase.transactionDate ?? ''}';

  int _stampOf(BillingPurchase purchase) =>
      int.tryParse(purchase.transactionDate ?? '') ?? 0;
}
