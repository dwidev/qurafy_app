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

  /// `PurchaseDetails.transactionDate` — waktu transaksi dalam milidetik
  /// (string dari plugin, bisa null). Dipakai untuk memilih pembelian terbaru
  /// per produk; tidak dikirim ke server.
  final String? transactionDate;

  /// `PurchaseWrapper.obfuscatedAccountId` dari Play Billing: hash akun yang
  /// memulai pembelian. Null untuk pembelian lama yang dibuat sebelum app
  /// mengisi `applicationUserName`; server tetap memutuskan kasus itu.
  final String? obfuscatedAccountId;

  final String? errorMessage;

  /// Produk dukungan sekali pakai (`qurafy_support_*`) yang harus di-consume
  /// setelah verify supaya bisa dibeli ulang.
  bool get isSupportContribution => productId.startsWith('qurafy_support_');

  const BillingPurchase({
    required this.productId,
    required this.status,
    required this.purchaseToken,
    this.purchaseId,
    this.transactionDate,
    this.obfuscatedAccountId,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [
    productId,
    status,
    purchaseToken,
    purchaseId,
    transactionDate,
    obfuscatedAccountId,
    errorMessage,
  ];
}
