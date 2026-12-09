import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/verify_purchase_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/purchase_reconciler.dart';

import '../helpers/fake_billing_service.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

const _productId = 'qurafy_pro_monthly';

const _proEntitlement = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
);

BillingPurchase _purchase({
  BillingPurchaseStatus status = BillingPurchaseStatus.purchased,
  String token = 'token-1',
}) => BillingPurchase(
  productId: _productId,
  status: status,
  purchaseToken: token,
  purchaseId: 'order-1',
);

void main() {
  late FakeBillingService billing;
  late MockSubscriptionRepository repository;
  late PurchaseReconciler reconciler;
  late int refreshes;

  void stubVerifySuccess() {
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer(
      (_) async => const VerifyPurchaseResult(entitlement: _proEntitlement),
    );
  }

  setUp(() {
    billing = FakeBillingService();
    repository = MockSubscriptionRepository();
    reconciler = PurchaseReconciler(billing, VerifyPurchaseUseCase(repository));
    refreshes = 0;
  });

  tearDown(() async {
    await reconciler.stop();
    await billing.dispose();
  });

  Future<void> start() => reconciler.start(
    refreshEntitlement: () async {
      refreshes++;
    },
  );

  test('a purchased event verifies without any paywall cubit open', () async {
    stubVerifySuccess();
    await start();

    billing.emit(_purchase());
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
    expect(refreshes, 1);
  });

  test('start and resume both reconcile owned purchases', () async {
    await start();

    expect(billing.startCalled, isTrue);
    expect(billing.restoreCalls, 1);

    await reconciler.onResume();
    expect(billing.restoreCalls, 2);
  });

  test('restored purchases from reconciliation are verified', () async {
    stubVerifySuccess();
    billing.restoredPurchases = [
      _purchase(status: BillingPurchaseStatus.restored),
    ];

    await start();
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
    expect(refreshes, 1);
  });

  test('a token is not verified twice concurrently', () async {
    final pending = Completer<VerifyPurchaseResult>();
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer((_) => pending.future);

    await start();
    billing.emit(_purchase());
    billing.emit(_purchase());
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);

    pending.complete(const VerifyPurchaseResult(entitlement: _proEntitlement));
    await pumpEventQueue();
    expect(refreshes, 1);
  });

  test('after stop no purchase is verified until the next login', () async {
    stubVerifySuccess();
    await start();
    await reconciler.stop();

    billing.emit(_purchase());
    await pumpEventQueue();

    verifyNever(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    );
  });

  test('resume before start is a no-op', () async {
    await reconciler.onResume();

    expect(billing.restoreCalls, 0);
  });
}
