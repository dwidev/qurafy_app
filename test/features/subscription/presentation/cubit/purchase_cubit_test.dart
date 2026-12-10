import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/subscription/data/datasources/billing_service.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_product.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/verify_purchase_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_state.dart';

import '../../helpers/fake_billing_service.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

const _productId = 'qurafy_pro_monthly';
const _product = BillingProduct(productId: _productId, price: 'Rp29.000');

const _proEntitlement = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
);

BillingPurchase _purchase(
  BillingPurchaseStatus status, {
  String token = 'token-1',
  String? purchaseId = 'order-1',
}) => BillingPurchase(
  productId: _productId,
  status: status,
  purchaseToken: token,
  purchaseId: purchaseId,
);

void main() {
  late FakeBillingService billing;
  late MockSubscriptionRepository repository;
  late PurchaseCubit cubit;

  void stubVerifySuccess() {
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer(
      (_) async => const VerifyPurchaseResult(
        entitlement: _proEntitlement,
        newlyUnlocked: ['first_pro_member'],
      ),
    );
  }

  setUp(() async {
    billing = FakeBillingService()..products = const [_product];
    repository = MockSubscriptionRepository();
    cubit = PurchaseCubit(billing, VerifyPurchaseUseCase(repository));
    await cubit.loadProducts(const [_productId]);
  });

  tearDown(() async {
    await cubit.close();
    await billing.dispose();
  });

  test('loads store products into the catalog', () {
    expect(cubit.productFor(_productId), _product);
    expect(cubit.state.isBusy, isFalse);
  });

  test('ignores a pending purchase until it is purchased', () async {
    stubVerifySuccess();

    billing.emit(_purchase(BillingPurchaseStatus.pending));
    await pumpEventQueue();

    expect(cubit.state.status, PurchaseStatus.pending);
    verifyNever(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    );
  });

  test('verifies a purchased event with token and order id', () async {
    stubVerifySuccess();

    billing.emit(_purchase(BillingPurchaseStatus.purchased));
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
    expect(cubit.state.status, PurchaseStatus.success);
    expect(cubit.state.newlyUnlocked, ['first_pro_member']);
    expect(cubit.state.entitlement, _proEntitlement);
  });

  test('verify failure surfaces the server message as an error', () async {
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

    billing.emit(_purchase(BillingPurchaseStatus.purchased));
    await pumpEventQueue();

    expect(cubit.state.status, PurchaseStatus.error);
    expect(cubit.state.message, 'Receipt tidak valid');
  });

  test('restore verifies restored purchases', () async {
    stubVerifySuccess();
    billing.restoredPurchases = [_purchase(BillingPurchaseStatus.restored)];

    await cubit.restore();
    await pumpEventQueue();

    expect(billing.restoreCalls, 1);
    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
    expect(cubit.state.status, PurchaseStatus.success);
  });

  test('restore with nothing to restore reports it honestly', () async {
    await cubit.restore();

    expect(cubit.state.status, PurchaseStatus.restoredNothing);
  });

  test('restore failure becomes an error', () async {
    billing.restoreError = const BillingException('Toko tidak tersedia');

    await cubit.restore();

    expect(cubit.state.status, PurchaseStatus.error);
    expect(cubit.state.message, 'Toko tidak tersedia');
  });

  test('buy launches the store flow once while it is busy', () async {
    await cubit.buy(_productId);
    await cubit.buy(_productId);

    expect(billing.buyCalls, [_productId]);
    expect(cubit.state.status, PurchaseStatus.purchasing);
  });

  test('buy failure becomes an error', () async {
    billing.buyError = const BillingException('Store error');

    await cubit.buy(_productId);

    expect(cubit.state.status, PurchaseStatus.error);
    expect(cubit.state.message, 'Store error');
  });

  test('buy without a loaded store product does not call the store', () async {
    await cubit.buy('qurafy_pro_yearly');

    expect(billing.buyCalls, isEmpty);
    expect(cubit.state.status, PurchaseStatus.error);
  });

  test('a canceled purchase is not verified', () async {
    billing.emit(_purchase(BillingPurchaseStatus.canceled));
    await pumpEventQueue();

    expect(cubit.state.status, PurchaseStatus.canceled);
    verifyNever(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    );
  });

  test('a purchase without a token is an error', () async {
    billing.emit(_purchase(BillingPurchaseStatus.purchased, token: ''));
    await pumpEventQueue();

    expect(cubit.state.status, PurchaseStatus.error);
  });
}
