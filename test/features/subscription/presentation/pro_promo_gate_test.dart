import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pro_promo_gate.dart';

import '../helpers/entitlement_test_helpers.dart';

/// Server yang panggilan pertamanya ditahan, panggilan berikutnya langsung.
class _HeldFirstRepository extends FakeEntitlementRepository {
  _HeldFirstRepository({super.entitlement});

  final Completer<void> firstGate = Completer<void>();
  EntitlementSnapshot? _firstResult;

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    getEntitlementsCalls++;
    if (getEntitlementsCalls == 1) {
      _firstResult = EntitlementSnapshot(entitlement: entitlement);
      await firstGate.future;
      return _firstResult!;
    }
    return EntitlementSnapshot(entitlement: entitlement);
  }
}

/// Server yang jawabannya ditahan sampai test membuka [gate].
class _GatedRepository extends FakeEntitlementRepository {
  _GatedRepository({super.entitlement});

  final Completer<void> gate = Completer<void>();

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    await gate.future;
    return super.getEntitlements();
  }
}

void main() {
  final freshUntil = DateTime.now().toUtc().add(const Duration(days: 1));

  group('shouldShowProPromotion', () {
    test(
      'true untuk status Gratis yang dikonfirmasi dari server, cache, basi',
      () {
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
        expect(
          shouldShowProPromotion(
            const EntitlementStale(freeEntitlement, 'offline'),
          ),
          isTrue,
        );
      },
    );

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

    test('true saat status gagal dimuat, false saat belum pasti', () {
      expect(shouldShowProPromotion(const EntitlementError('offline')), isTrue);
      expect(shouldShowProPromotion(const EntitlementInitial()), isFalse);
      expect(shouldShowProPromotion(const EntitlementLoading()), isFalse);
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
      'tetap belum pasti setelah timeout: promo, tidak menggantung',
      () async {
        final cubit = buildEntitlementCubit(_GatedRepository());

        final stopwatch = Stopwatch()..start();
        final state = await resolvedEntitlementForPromotion(
          cubit,
          language: 'id',
          timeout: const Duration(milliseconds: 20),
        );
        stopwatch.stop();

        expect(
          AppRouter.destinationAfterAuth(state),
          AppRouter.proPromotionPath,
        );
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

    test(
      'state milik akun lama tidak dipakai; refresh untuk akun aktif',
      () async {
        final session = FakeAuthRepository(user: testUser('A'));
        final repository = FakeEntitlementRepository(
          entitlement: proEntitlement,
        );
        final cubit = buildEntitlementCubit(repository, session: session);
        await cubit.start(language: 'id');
        expect(cubit.stateOwnerUserId, 'A');
        final callsAfterA = repository.getEntitlementsCalls;

        // Login akun B yang Gratis tanpa sempat clear() akun A.
        session.user = testUser('B');
        repository.entitlement = freeEntitlement;

        final state = await resolvedEntitlementForPromotion(
          cubit,
          language: 'id',
          activeUserId: 'B',
        );

        expect(
          AppRouter.destinationAfterAuth(state),
          AppRouter.proPromotionPath,
        );
        expect(cubit.stateOwnerUserId, 'B');
        expect(repository.getEntitlementsCalls, callsAfterA + 1);
        await cubit.close();
      },
    );

    test('state milik akun yang sama dipakai tanpa request tambahan', () async {
      final session = FakeAuthRepository(user: testUser('A'));
      final repository = FakeEntitlementRepository(entitlement: proEntitlement);
      final cubit = buildEntitlementCubit(repository, session: session);
      await cubit.start(language: 'id');

      final state = await resolvedEntitlementForPromotion(
        cubit,
        language: 'id',
        activeUserId: 'A',
      );

      expect(AppRouter.destinationAfterAuth(state), AppRouter.dashboardPath);
      expect(repository.getEntitlementsCalls, 1);
      await cubit.close();
    });

    test(
      'login B saat request A menggantung: promo untuk B, bukan state A',
      () async {
        final session = FakeAuthRepository(user: testUser('A'));
        final repository = _HeldFirstRepository(entitlement: proEntitlement);
        final cubit = buildEntitlementCubit(repository, session: session);

        final requestA = cubit.start(language: 'id'); // call 1 tertahan
        await Future<void>.delayed(Duration.zero);

        await cubit.clear();
        session.user = testUser('B');
        repository.entitlement = freeEntitlement;

        final state = await resolvedEntitlementForPromotion(
          cubit,
          language: 'id',
          activeUserId: 'B',
        );

        expect(
          AppRouter.destinationAfterAuth(state),
          AppRouter.proPromotionPath,
        );
        expect(cubit.stateOwnerUserId, 'B');

        // Hasil request A yang telat tidak boleh menimpa state B.
        repository.firstGate.complete();
        await requestA;
        expect(cubit.stateOwnerUserId, 'B');
        expect(cubit.current.isPro, false);
        await cubit.close();
      },
    );

    test(
      'login A saat request B menggantung: hasil B dibuang, A Pro',
      () async {
        final session = FakeAuthRepository(user: testUser('B'));
        final repository = _HeldFirstRepository(entitlement: freeEntitlement);
        final cubit = buildEntitlementCubit(repository, session: session);

        final requestB = cubit.start(language: 'id'); // call 1 tertahan
        await Future<void>.delayed(Duration.zero);

        await cubit.clear();
        session.user = testUser('A');
        repository.entitlement = proEntitlement;

        final state = await resolvedEntitlementForPromotion(
          cubit,
          language: 'id',
          activeUserId: 'A',
        );

        expect(AppRouter.destinationAfterAuth(state), AppRouter.dashboardPath);
        expect(cubit.stateOwnerUserId, 'A');

        repository.firstGate.complete();
        await requestB;
        expect(cubit.stateOwnerUserId, 'A');
        expect(cubit.current.isPro, true);
        await cubit.close();
      },
    );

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
    test('Gratis, error, dan status belum pasti diarahkan ke promo', () {
      for (final state in <EntitlementState>[
        const EntitlementLoaded(freeEntitlement),
        EntitlementFromCache(freeEntitlement, freshUntil: freshUntil),
        const EntitlementStale(freeEntitlement, 'offline'),
        const EntitlementError('offline'),
        // Hasil timeout: status tetap belum pasti, promo tetap tampil.
        const EntitlementInitial(),
        const EntitlementLoading(),
      ]) {
        expect(
          AppRouter.destinationAfterAuth(state),
          AppRouter.proPromotionPath,
          reason: '$state',
        );
      }
    });

    test('Pro diarahkan ke beranda', () {
      for (final state in <EntitlementState>[
        const EntitlementLoaded(proEntitlement),
        EntitlementFromCache(proEntitlement, freshUntil: freshUntil),
        const EntitlementStale(proEntitlement, 'offline'),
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
