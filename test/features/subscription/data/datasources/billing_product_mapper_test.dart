import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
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
      expect(
        catalog.products
            .firstWhere((p) => p.productId == 'qurafy_pro_yearly')
            .hasFreeTrial,
        isFalse,
      );
      // Pembelian memakai entri trial, yang membawa offerToken trial.
      expect(catalog.purchasable['qurafy_pro_monthly']!.rawPrice, 0);
    });
  });
}
