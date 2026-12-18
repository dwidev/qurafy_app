import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/core/utils/obfuscated_account_id.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/subscription/data/datasources/billing_service.dart';
import 'package:qurafy_app/features/subscription/data/datasources/verified_purchase_token_store.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_product.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/owned_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/verify_purchase_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_state.dart';
import 'package:qurafy_app/features/subscription/presentation/purchase_reconciler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/entitlement_test_helpers.dart';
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
  String? transactionDate,
}) => BillingPurchase(
  productId: _productId,
  status: status,
  purchaseToken: token,
  purchaseId: purchaseId,
  transactionDate: transactionDate,
);

void main() {
  late FakeBillingService billing;
  late MockSubscriptionRepository repository;
  late PurchaseReconciler reconciler;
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
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    billing = FakeBillingService()..products = const [_product];
    repository = MockSubscriptionRepository();
    reconciler = PurchaseReconciler(
      billing,
      VerifyPurchaseUseCase(repository),
      VerifiedPurchaseTokenStore(QurafyPreferenceStore(prefs)),
      GetCurrentUserUseCase(FakeAuthRepository(user: testUser('user-1'))),
      coalesceWindow: Duration.zero,
    );
    await reconciler.start(applyEntitlement: (_) async {});
    cubit = PurchaseCubit(
      billing,
      reconciler,
      GetCurrentUserUseCase(FakeAuthRepository(user: testUser('user-1'))),
    );
    await cubit.loadProducts(const [_productId]);
  });

  tearDown(() async {
    await cubit.close();
    await reconciler.dispose();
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

  test('verifies a purchased event once even with the page open', () async {
    stubVerifySuccess();

    billing.emit(_purchase(BillingPurchaseStatus.purchased));
    await pumpEventQueue();

    // Reconciler dan cubit sama-sama mendengar stream; hanya reconciler
    // yang boleh menembak verify.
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

    final restoreCallsBefore = billing.restoreCalls;
    await cubit.restore();

    expect(billing.restoreCalls, restoreCallsBefore + 1);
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
    expect(
      billing.buyApplicationUserNames.single,
      obfuscatedAccountIdFor('user-1'),
    );
    expect(billing.buyApplicationUserNames.single, isNot('user-1'));
    expect(cubit.state.status, PurchaseStatus.purchasing);
  });

  test(
    'buyConsumable memanggil billing consumable tanpa gate kepemilikan',
    () async {
      billing.ownedProductIds = {'qurafy_support_19k'};

      await cubit.buyConsumable('qurafy_support_19k');

      expect(billing.consumableCalls, ['qurafy_support_19k']);
      expect(
        billing.consumableApplicationUserNames.single,
        obfuscatedAccountIdFor('user-1'),
      );
      expect(billing.buyCalls, isEmpty);
      expect(cubit.state.status, PurchaseStatus.purchasing);
    },
  );

  test('produk yang sudah dimiliki tidak meluncurkan billing', () async {
    billing.ownedProductIds = {_productId};
    await cubit.loadProducts(const [_productId]);

    await cubit.buy(_productId);

    expect(billing.buyCalls, isEmpty);
    expect(cubit.state.status, PurchaseStatus.alreadyOwned);
    expect(cubit.state.alreadyOwnedProductId, _productId);
  });

  test(
    'produk lain yang dimiliki tidak menghalangi pembelian monthly',
    () async {
      const yearly = BillingProduct(
        productId: 'qurafy_pro_yearly',
        price: 'Rp199.000',
      );
      billing.products = const [_product, yearly];
      await cubit.loadProducts(const [_productId, 'qurafy_pro_yearly']);
      billing.ownedProductIds = {'qurafy_pro_yearly'};
      await cubit.loadProducts(const [_productId, 'qurafy_pro_yearly']);

      await cubit.buy(_productId);

      expect(billing.buyCalls, [_productId]);
      expect(cubit.state.status, PurchaseStatus.purchasing);
    },
  );

  test('cek kepemilikan gagal tidak memblokir pembelian', () async {
    billing.ownedQueryError = const BillingException('query gagal');
    await cubit.loadProducts(const [_productId]);

    await cubit.buy(_productId);

    expect(billing.buyCalls, [_productId]);
    expect(cubit.state.status, PurchaseStatus.purchasing);
  });

  test(
    'launch ditolak sekali -> bersihkan owned lalu retry berhasil',
    () async {
      billing.consumableResultQueue.addAll([false, true]);

      await cubit.buyConsumable('qurafy_support_19k');

      expect(billing.consumableCalls, [
        'qurafy_support_19k',
        'qurafy_support_19k',
      ]);
      expect(cubit.state.status, PurchaseStatus.purchasing);
    },
  );

  test('owned support dibersihkan sebelum launch', () async {
    stubVerifySuccess();
    billing.ownedPurchases = const [
      OwnedPurchase(
        productId: 'qurafy_support_19k',
        purchaseToken: 'token-lama',
      ),
    ];

    await cubit.buyConsumable('qurafy_support_19k');

    expect(billing.consumedTokens, ['token-lama']);
    expect(billing.consumableCalls, ['qurafy_support_19k']);
  });

  test('retry tetap gagal -> error ke UI', () async {
    billing.consumableResult = false;

    await cubit.buyConsumable('qurafy_support_19k');

    expect(billing.consumableCalls, hasLength(2));
    expect(cubit.state.status, PurchaseStatus.error);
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

  test('page open does not add a verify for an old and new token', () async {
    stubVerifySuccess();

    billing.emit(
      _purchase(
        BillingPurchaseStatus.restored,
        token: 'token-old',
        transactionDate: '1000',
      ),
    );
    billing.emit(
      _purchase(
        BillingPurchaseStatus.purchased,
        token: 'token-new',
        transactionDate: '2000',
      ),
    );
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-new',
        transactionId: 'order-1',
      ),
    ).called(1);
    verifyNever(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-old',
        transactionId: 'order-1',
      ),
    );
  });
}
