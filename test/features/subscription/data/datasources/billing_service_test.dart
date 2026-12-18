import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/subscription/data/datasources/billing_service.dart';

const _productId = 'qurafy_pro_monthly';

PricingPhaseWrapper _phase({
  required int micros,
  required String price,
  required String period,
}) => PricingPhaseWrapper(
  billingCycleCount: micros == 0 ? 1 : 0,
  billingPeriod: period,
  formattedPrice: price,
  priceAmountMicros: micros,
  priceCurrencyCode: 'IDR',
  recurrenceMode: micros == 0
      ? RecurrenceMode.finiteRecurring
      : RecurrenceMode.infiniteRecurring,
);

SubscriptionOfferDetailsWrapper _offer({
  required String token,
  required List<PricingPhaseWrapper> phases,
}) => SubscriptionOfferDetailsWrapper(
  basePlanId: 'monthly',
  offerTags: const [],
  offerIdToken: token,
  pricingPhases: phases,
);

ProductDetailsResponse _catalog() => ProductDetailsResponse(
  productDetails: GooglePlayProductDetails.fromProductDetails(
    ProductDetailsWrapper(
      description: '',
      name: '',
      productId: _productId,
      productType: ProductType.subs,
      subscriptionOfferDetails: [
        _offer(
          token: 'base',
          phases: [_phase(micros: 29000000, price: 'Rp29.000', period: 'P1M')],
        ),
        _offer(
          token: 'trial-7d',
          phases: [
            _phase(micros: 0, price: 'Rp0', period: 'P7D'),
            _phase(micros: 29000000, price: 'Rp29.000', period: 'P1M'),
          ],
        ),
      ],
      title: 'Qurafy Pro',
    ),
  ),
  notFoundIDs: const [],
  error: null,
);

class MockInAppPurchase extends Mock implements InAppPurchase {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      PurchaseParam(
        productDetails: ProductDetails(
          id: 'fallback',
          title: 'fallback',
          description: 'fallback',
          price: 'Rp0',
          rawPrice: 0,
          currencyCode: 'IDR',
        ),
      ),
    );
  });

  test(
    'buy launches Play with the trial offerToken picked by the catalog',
    () async {
      final launched = <PurchaseParam>[];
      final service = PlayBillingService(
        queryProductDetails: (_) async => _catalog(),
        launchPurchase: (param) async {
          launched.add(param);
          return true;
        },
      );

      final products = await service.queryProducts({_productId});
      expect(products.single.offerToken, 'trial-7d');

      expect(
        await service.buySubscription(
          _productId,
          applicationUserName: 'hash-akun',
        ),
        isTrue,
      );

      final param = launched.single;
      expect(param, isA<GooglePlayPurchaseParam>());
      expect(param.productDetails.id, _productId);
      expect(param.applicationUserName, 'hash-akun');
      expect((param as GooglePlayPurchaseParam).offerToken, 'trial-7d');
    },
  );

  test('buy without a loaded product never reaches the store', () async {
    final launched = <PurchaseParam>[];
    final service = PlayBillingService(
      queryProductDetails: (_) async => _catalog(),
      launchPurchase: (param) async {
        launched.add(param);
        return true;
      },
    );

    await expectLater(
      service.buySubscription(_productId),
      throwsA(isA<BillingException>()),
    );
    expect(launched, isEmpty);
  });

  test('queryOwnedProductIds memakai hasil kueri pembelian lama', () async {
    final service = PlayBillingService(
      queryOwnedProductIdsOverride: () async => {'qurafy_pro_monthly'},
    );

    expect(await service.queryOwnedProductIds(), {'qurafy_pro_monthly'});
  });

  test('buyConsumable tidak membiarkan plugin consume di klien', () async {
    final iap = MockInAppPurchase();
    when(
      () => iap.buyConsumable(
        purchaseParam: any(named: 'purchaseParam'),
        autoConsume: false,
      ),
    ).thenAnswer((_) async => true);
    final service = PlayBillingService(
      iap: iap,
      queryProductDetails: (_) async => _catalog(),
    );

    await service.querySupportProducts({_productId});
    expect(await service.buyConsumable(_productId), isTrue);

    verify(
      () => iap.buyConsumable(
        purchaseParam: any(named: 'purchaseParam'),
        autoConsume: false,
      ),
    ).called(1);
  });

  test('buyConsumable meluncurkan pembelian sekali pakai', () async {
    final launched = <PurchaseParam>[];
    final service = PlayBillingService(
      queryProductDetails: (_) async => _catalog(),
      launchConsumable: (param) async {
        launched.add(param);
        return true;
      },
    );

    await service.querySupportProducts({_productId});
    expect(
      await service.buyConsumable(_productId, applicationUserName: 'uuid-akun'),
      isTrue,
    );
    expect(launched.single.productDetails.id, _productId);
    expect(launched.single.applicationUserName, 'uuid-akun');
  });

  test('consumePurchase menelan kegagalan already consumed', () async {
    var calls = 0;
    final service = PlayBillingService(
      consumePurchaseOverride: (token) async {
        calls++;
        throw Exception('already consumed');
      },
    );

    expect(await service.consumePurchase('token-1'), isFalse);
    expect(calls, 1);
  });
}
