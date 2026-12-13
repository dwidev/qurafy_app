import 'package:equatable/equatable.dart';

/// Pembelian yang masih dimiliki akun Play aktif.
class OwnedPurchase extends Equatable {
  final String productId;
  final String purchaseToken;

  /// Pembayaran belum settle. Play menolak consume untuk status ini, jadi sapu
  /// owned support harus melewatinya sampai event purchased/restored datang.
  final bool isPending;

  const OwnedPurchase({
    required this.productId,
    required this.purchaseToken,
    this.isPending = false,
  });

  bool get isSupportContribution => productId.startsWith('qurafy_support_');

  @override
  List<Object?> get props => [productId, purchaseToken, isPending];
}
