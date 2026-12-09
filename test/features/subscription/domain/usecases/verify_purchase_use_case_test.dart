import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/verify_purchase_use_case.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  late MockSubscriptionRepository repository;
  late VerifyPurchaseUseCase useCase;

  const proEntitlement = Entitlement(
    tier: SubscriptionTier.pro,
    status: SubscriptionStatus.active,
  );

  setUp(() {
    repository = MockSubscriptionRepository();
    useCase = VerifyPurchaseUseCase(repository);
  });

  test('passes product, token, and order id to the repository', () async {
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer(
      (_) async => const VerifyPurchaseResult(entitlement: proEntitlement),
    );

    final result = await useCase(
      const VerifyPurchaseParams(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    );

    expect(
      result
          .getOrElse(
            (_) => const VerifyPurchaseResult(entitlement: Entitlement.free),
          )
          .entitlement,
      proEntitlement,
    );
    verify(
      () => repository.verifyPurchase(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
  });

  test('server rejection becomes a failure, not an entitlement', () async {
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenThrow(
      const ServerException(
        message: 'Receipt tidak valid',
        code: 'PURCHASE_RECEIPT_INVALID',
        statusCode: 422,
      ),
    );

    final result = await useCase(
      const VerifyPurchaseParams(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'token-1',
      ),
    );

    expect(result.isLeft(), isTrue);
    expect(
      result.fold((failure) => failure.code, (_) => null),
      'PURCHASE_RECEIPT_INVALID',
    );
  });
}
