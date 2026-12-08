import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pro_promo_gate.dart';

import '../helpers/entitlement_test_helpers.dart';

/// Server yang jawabannya ditahan sampai test membuka [gate].
class _GatedRepository extends FakeEntitlementRepository {
  _GatedRepository({super.entitlement});

  final Completer<void> gate = Completer<void>();

  @override
  Future<Entitlement> getEntitlements() async {
    await gate.future;
    return super.getEntitlements();
  }
}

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

  group('resolvedEntitlementForPromotion', () {
    test('belum pasti lalu server menjawab Gratis: promo', () async {
      final cubit = buildEntitlementCubit(
        FakeEntitlementRepository(entitlement: freeEntitlement),
      );

      final state = await resolvedEntitlementForPromotion(
        cubit,
        language: 'id',
      );

      expect(AppRouter.destinationAfterAuth(state), AppRouter.proPromotionPath);
      await cubit.close();
    });

    test('belum pasti lalu server menjawab Pro: beranda', () async {
      final cubit = buildEntitlementCubit(
        FakeEntitlementRepository(entitlement: proEntitlement),
      );

      final state = await resolvedEntitlementForPromotion(
        cubit,
        language: 'id',
      );

      expect(AppRouter.destinationAfterAuth(state), AppRouter.dashboardPath);
      await cubit.close();
    });

    test(
      'tetap belum pasti setelah timeout: beranda, tidak menggantung',
      () async {
        final cubit = buildEntitlementCubit(_GatedRepository());

        final stopwatch = Stopwatch()..start();
        final state = await resolvedEntitlementForPromotion(
          cubit,
          language: 'id',
          timeout: const Duration(milliseconds: 20),
        );
        stopwatch.stop();

        expect(AppRouter.destinationAfterAuth(state), AppRouter.dashboardPath);
        expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
        await cubit.close();
      },
    );

    test('dua pemanggil bersamaan hanya memulai satu request', () async {
      final repository = _GatedRepository(entitlement: freeEntitlement);
      final cubit = buildEntitlementCubit(repository);

      final first = resolvedEntitlementForPromotion(cubit, language: 'id');
      final second = resolvedEntitlementForPromotion(cubit, language: 'id');
      await Future<void>.delayed(Duration.zero);
      repository.gate.complete();

      final results = await Future.wait([first, second]);

      expect(repository.getEntitlementsCalls, 1);
      for (final state in results) {
        expect(
          AppRouter.destinationAfterAuth(state),
          AppRouter.proPromotionPath,
        );
      }
      await cubit.close();
    });

    test('status sudah pasti tidak memanggil server lagi', () async {
      final repository = FakeEntitlementRepository(entitlement: proEntitlement);
      final cubit = buildEntitlementCubit(repository);
      await cubit.start(language: 'id');

      final state = await resolvedEntitlementForPromotion(
        cubit,
        language: 'id',
      );

      expect(repository.getEntitlementsCalls, 1);
      expect(AppRouter.destinationAfterAuth(state), AppRouter.dashboardPath);
      await cubit.close();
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
