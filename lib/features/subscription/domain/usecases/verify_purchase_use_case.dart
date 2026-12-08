import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/entitlement.dart';
import '../repositories/subscription_repository.dart';

class VerifyPurchaseParams extends Equatable {
  final String productId;
  final String purchaseToken;
  final String? transactionId;

  const VerifyPurchaseParams({
    required this.productId,
    required this.purchaseToken,
    this.transactionId,
  });

  @override
  List<Object?> get props => [productId, purchaseToken, transactionId];
}

/// Menyerahkan bukti pembelian toko ke server, yang memverifikasi ke Play
/// Developer API lalu menulis entitlement. Klien tidak pernah mempercayai
/// pembelian sebelum server menjawab.
@injectable
class VerifyPurchaseUseCase extends UseCase<Entitlement, VerifyPurchaseParams> {
  final SubscriptionRepository _repository;

  const VerifyPurchaseUseCase(this._repository);

  @override
  Future<Entitlement> processCall(VerifyPurchaseParams params) {
    return _repository.verifyPurchase(
      productId: params.productId,
      purchaseToken: params.purchaseToken,
      transactionId: params.transactionId,
    );
  }
}
