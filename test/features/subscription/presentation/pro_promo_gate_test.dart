import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pro_promo_gate.dart';

import '../helpers/entitlement_test_helpers.dart';

void main() {
  final freshUntil = DateTime.now().toUtc().add(const Duration(days: 1));

  group('shouldShowProPromotion', () {
    test('hanya true untuk status Gratis yang dikonfirmasi', () {
      expect(
        shouldShowProPromotion(const EntitlementLoaded(freeEntitlement)),
        isTrue,
      );
      expect(
        shouldShowProPromotion(
          EntitlementFromCache(freeEntitlement, freshUntil: freshUntil),
        ),
        isTrue,
      );
    });

    test('false untuk Pro dari server maupun cache/basi', () {
      expect(
        shouldShowProPromotion(const EntitlementLoaded(proEntitlement)),
        isFalse,
      );
      expect(
        shouldShowProPromotion(
          EntitlementFromCache(proEntitlement, freshUntil: freshUntil),
        ),
        isFalse,
      );
      expect(
        shouldShowProPromotion(
          const EntitlementStale(proEntitlement, 'offline'),
        ),
        isFalse,
      );
    });

    test('false saat status belum pasti atau gagal dimuat', () {
      expect(shouldShowProPromotion(const EntitlementInitial()), isFalse);
      expect(shouldShowProPromotion(const EntitlementLoading()), isFalse);
      expect(
        shouldShowProPromotion(const EntitlementError('offline')),
        isFalse,
      );
      expect(
        shouldShowProPromotion(
          const EntitlementStale(freeEntitlement, 'offline'),
        ),
        isFalse,
      );
    });
  });

  group('AppRouter.destinationAfterAuth', () {
    test('Gratis terkonfirmasi diarahkan ke promo', () {
      expect(
        AppRouter.destinationAfterAuth(
          const EntitlementLoaded(freeEntitlement),
        ),
        AppRouter.proPromotionPath,
      );
    });

    test('Pro dan status belum pasti diarahkan ke beranda', () {
      for (final state in <EntitlementState>[
        const EntitlementLoaded(proEntitlement),
        const EntitlementInitial(),
        const EntitlementLoading(),
        const EntitlementError('offline'),
      ]) {
        expect(
          AppRouter.destinationAfterAuth(state),
          AppRouter.dashboardPath,
          reason: '$state',
        );
      }
    });
  });
}
