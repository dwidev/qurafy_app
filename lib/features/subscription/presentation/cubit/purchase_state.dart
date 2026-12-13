import 'package:equatable/equatable.dart';

import '../../domain/entities/entitlement.dart';

/// Tahapan alur pembelian yang terlihat oleh UI.
///
/// `pending` dan `canceled` tidak ada di daftar inti tetapi dibutuhkan layar
/// untuk memberi tahu pengguna; keduanya bukan kegagalan.
enum PurchaseStatus {
  idle,
  loading,
  purchasing,
  pending,
  verifying,
  success,
  canceled,

  /// Restore selesai tanpa satu pun pembelian yang bisa diverifikasi.
  restoredNothing,

  /// Akun Play aktif sudah memiliki produk yang hendak dibeli.
  alreadyOwned,
  error,
}

class PurchaseState extends Equatable {
  final PurchaseStatus status;

  /// Pesan dari server/toko; bisa kosong bila kegagalan terjadi di klien.
  final String message;

  /// Lencana baru dari server pada verifikasi ini (mis. `first_pro_member`).
  /// Kosong bila tidak ada; overlay hanya ditampilkan bila berisi.
  final List<String> newlyUnlocked;

  /// Entitlement terbaru dari server pada verifikasi ini, bila ada.
  /// Halaman memakainya langsung alih-alih memicu GET susulan.
  final Entitlement? entitlement;

  /// Produk yang sudah dimiliki saat [status] `alreadyOwned`.
  final String? alreadyOwnedProductId;

  const PurchaseState({
    this.status = PurchaseStatus.idle,
    this.message = '',
    this.newlyUnlocked = const [],
    this.entitlement,
    this.alreadyOwnedProductId,
  });

  /// Benar selama alur berjalan — dipakai untuk menonaktifkan CTA.
  bool get isBusy =>
      status == PurchaseStatus.loading ||
      status == PurchaseStatus.purchasing ||
      status == PurchaseStatus.pending ||
      status == PurchaseStatus.verifying;

  @override
  List<Object?> get props => [
    status,
    message,
    newlyUnlocked,
    alreadyOwnedProductId,
  ];
}
