import 'package:equatable/equatable.dart';

/// Pembelian yang masih dimiliki akun Play aktif.
class OwnedPurchase extends Equatable {
  final String productId;
  final String purchaseToken;

  const OwnedPurchase({required this.productId, required this.purchaseToken});

  bool get isSupportContribution => productId.startsWith('qurafy_support_');

  @override
  List<Object?> get props => [productId, purchaseToken];
}
