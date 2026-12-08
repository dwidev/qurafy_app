import 'package:equatable/equatable.dart';

/// Status pembelian seperti dilaporkan toko.
enum BillingPurchaseStatus { pending, purchased, restored, canceled, error }

/// Pembelian yang sudah diterjemahkan dari tipe SDK toko.
///
/// Presentasi tidak boleh menyentuh `PurchaseDetails`: hanya model ini yang
/// keluar dari lapisan data.
class BillingPurchase extends Equatable {
  final String productId;

  final BillingPurchaseStatus status;

  /// `PurchaseDetails.verificationData.serverVerificationData` — token yang
  /// diverifikasi server.
  final String purchaseToken;

  /// `PurchaseDetails.purchaseID` — order id Play (opsional untuk server).
  final String? purchaseId;

  final String? errorMessage;

  const BillingPurchase({
    required this.productId,
    required this.status,
    required this.purchaseToken,
    this.purchaseId,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [
    productId,
    status,
    purchaseToken,
    purchaseId,
    errorMessage,
  ];
}
