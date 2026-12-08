import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:qurafy_app/features/subscription/data/datasources/billing_product_mapper.dart';

ProductDetails _details({
  String id = 'qurafy_pro_monthly',
  String price = 'Rp29.000',
  double rawPrice = 29000,
}) => ProductDetails(
  id: id,
  title: 'Qurafy Pro',
  description: '',
  price: price,
  rawPrice: rawPrice,
  currencyCode: 'IDR',
);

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

ProductDetailsResponse _subscriptionCatalog(
  List<SubscriptionOfferDetailsWrapper> offers, {
  String id = 'qurafy_pro_monthly',
}) => ProductDetailsResponse(
  productDetails: GooglePlayProductDetails.fromProductDetails(
    ProductDetailsWrapper(
      description: '',
      name: '',
      productId: id,
      productType: ProductType.subs,
      subscriptionOfferDetails: offers,
      title: 'Qurafy Pro',
    ),
  ),
  notFoundIDs: const [],
  error: null,
);

void main() {
  group('selectPurchaseDetails', () {
    test('prefers the offer whose first pricing phase is free', () {
      final base = _details(price: 'Rp29.000');
      final trial = _details(price: 'Rp0', rawPrice: 0);

      expect(selectPurchaseDetails([base, trial]), same(trial));
    });

    test('falls back to the first offer when no trial exists', () {
      final first = _details(price: 'Rp29.000');
      final second = _details(price: 'Rp49.000', rawPrice: 49000);

      expect(selectPurchaseDetails([first, second]), same(first));
    });
  });

  group('selectOfferIndex', () {
    test('prefers the trial offer with a 7 day free phase', () {
      final offers = [
        _offer(
          token: 'trial-3d',
          phases: [
            _phase(micros: 0, price: 'Rp0', period: 'P3D'),
            _phase(micros: 29000000, price: 'Rp29.000', period: 'P1M'),
          ],
        ),
        _offer(
          token: 'trial-7d',
          phases: [
            _phase(micros: 0, price: 'Rp0', period: 'P7D'),
            _phase(micros: 29000000, price: 'Rp29.000', period: 'P1M'),
          ],
        ),
        _offer(
          token: 'base',
          phases: [_phase(micros: 29000000, price: 'Rp29.000', period: 'P1M')],
        ),
      ];

      expect(selectOfferIndex(offers), 1);
    });

    test('falls back to the first offer when none has a free phase', () {
      final offers = [
        _offer(
          token: 'base',
          phases: [_phase(micros: 29000000, price: 'Rp29.000', period: 'P1M')],
        ),
        _offer(
          token: 'other',
          phases: [_phase(micros: 49000000, price: 'Rp49.000', period: 'P1M')],
        ),
      ];

      expect(selectOfferIndex(offers), 0);
    });
  });

  group('mapBillingCatalog', () {
    test('groups offers per SKU and shows the paid price, not Rp0', () {
      final catalog = mapBillingCatalog(
        ProductDetailsResponse(
          productDetails: [
            _details(price: 'Rp0', rawPrice: 0),
            _details(price: 'Rp29.000'),
            _details(
              id: 'qurafy_pro_yearly',
              price: 'Rp199.000',
              rawPrice: 199000,
            ),
          ],
          notFoundIDs: const [],
          error: null,
        ),
      );

      expect(catalog.products, hasLength(2));
      final monthly = catalog.products.firstWhere(
        (p) => p.productId == 'qurafy_pro_monthly',
      );
      expect(monthly.price, 'Rp29.000');
      expect(monthly.hasFreeTrial, isTrue);
      expect(monthly.offerToken, isNull);
      expect(
        catalog.products
            .firstWhere((p) => p.productId == 'qurafy_pro_yearly')
            .hasFreeTrial,
        isFalse,
      );
      // Pembelian memakai entri trial.
      expect(catalog.purchasable['qurafy_pro_monthly']!.rawPrice, 0);
    });

    test('carries the chosen trial offerToken on the domain product', () {
      final catalog = mapBillingCatalog(
        _subscriptionCatalog([
          _offer(
            token: 'base',
            phases: [
              _phase(micros: 29000000, price: 'Rp29.000', period: 'P1M'),
            ],
          ),
          _offer(
            token: 'trial-7d',
            phases: [
              _phase(micros: 0, price: 'Rp0', period: 'P7D'),
              _phase(micros: 29000000, price: 'Rp29.000', period: 'P1M'),
            ],
          ),
        ]),
      );

      final product = catalog.products.single;
      expect(product.hasFreeTrial, isTrue);
      expect(product.price, 'Rp29.000');
      expect(product.offerToken, 'trial-7d');

      final purchasable = catalog.purchasable['qurafy_pro_monthly']!;
      expect(purchasable.rawPrice, 0);
      expect((purchasable as GooglePlayProductDetails).subscriptionIndex, 1);
    });

    test('without a trial, keeps the first offer token and paid price', () {
      final catalog = mapBillingCatalog(
        _subscriptionCatalog([
          _offer(
            token: 'base',
            phases: [
              _phase(micros: 29000000, price: 'Rp29.000', period: 'P1M'),
            ],
          ),
        ]),
      );

      expect(catalog.products.single.offerToken, 'base');
      expect(catalog.products.single.price, 'Rp29.000');
      expect(catalog.products.single.hasFreeTrial, isFalse);
    });
  });
}
