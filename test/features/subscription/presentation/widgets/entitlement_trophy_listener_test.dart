import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/acknowledge_entitlement_trophies_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/entitlement_trophy_presenter.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_trophy_listener.dart';

import '../../helpers/entitlement_test_helpers.dart';

class _MockAckUseCase extends Mock
    implements AcknowledgeEntitlementTrophiesUseCase {}

const _pro = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
);

const _live = EntitlementLoaded(
  _pro,
  newlyUnlocked: ['first_pro_member', 'mystery_code'],
);

/// Menjalankan jalur yang sama dengan [EntitlementTrophyListener] di akar
/// aplikasi: tampil lewat gerbang presenter asli, lalu ack ke server.
Future<void> _runRootListener(
  FakeEntitlementRepository repository,
  List<String> codes, {
  ValueChanged<List<String>>? onPresent,
}) {
  return handleEntitlementTrophyCodes(
    isAuthenticated: true,
    codes: codes,
    present: (codes) async {
      if (!EntitlementTrophyPresenter.tryBegin(codes)) return false;
      onPresent?.call(codes);
      EntitlementTrophyPresenter.debugSetShowing(false);
      return true;
    },
    acknowledge: (codes) => acknowledgeTrophiesSafely(
      AcknowledgeEntitlementTrophiesUseCase(repository),
      codes,
    ),
  );
}

Future<void> _runRootListenerState(
  FakeEntitlementRepository repository,
  EntitlementState state, {
  ValueChanged<List<String>>? onPresent,
}) {
  return handleEntitlementTrophyState(
    isAuthenticated: true,
    state: state,
    present: (codes) async {
      if (!EntitlementTrophyPresenter.tryBegin(codes)) return false;
      onPresent?.call(codes);
      // Carousel ditutup: overlay tidak lagi tampil.
      EntitlementTrophyPresenter.debugSetShowing(false);
      return true;
    },
    acknowledge: (codes) => acknowledgeTrophiesSafely(
      AcknowledgeEntitlementTrophiesUseCase(repository),
      codes,
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const AcknowledgeEntitlementTrophiesParams([]));
  });

  setUp(EntitlementTrophyPresenter.reset);
  tearDown(EntitlementTrophyPresenter.reset);

  group('handleEntitlementTrophyState', () {
    test('tidak menampilkan overlay saat belum login', () async {
      var presentCalls = 0;
      var ackCalls = 0;

      await handleEntitlementTrophyState(
        isAuthenticated: false,
        state: _live,
        present: (_) async {
          presentCalls++;
          return true;
        },
        acknowledge: (_) async => ackCalls++,
      );

      expect(presentCalls, 0);
      expect(ackCalls, 0);
    });

    test('cache tidak membawa kode, jadi tidak ada overlay', () async {
      var presentCalls = 0;

      await handleEntitlementTrophyState(
        isAuthenticated: true,
        state: EntitlementFromCache(
          _pro,
          freshUntil: DateTime.now().toUtc().add(const Duration(days: 1)),
        ),
        present: (_) async {
          presentCalls++;
          return true;
        },
        acknowledge: (_) async {},
      );

      expect(presentCalls, 0);
    });

    test('ack dipanggil dengan semua kode setelah carousel ditutup', () async {
      final events = <String>[];
      List<String>? acked;

      await handleEntitlementTrophyState(
        isAuthenticated: true,
        state: _live,
        present: (codes) async {
          events.add('present:${codes.join(',')}');
          return true;
        },
        acknowledge: (codes) async {
          events.add('ack');
          acked = codes;
        },
      );

      expect(events, ['present:first_pro_member,mystery_code', 'ack']);
      expect(acked, ['first_pro_member', 'mystery_code']);
    });

    test('overlay dilewati: kode dibiarkan menunggu, tanpa ack', () async {
      var ackCalls = 0;

      await handleEntitlementTrophyState(
        isAuthenticated: true,
        state: _live,
        present: (_) async => false,
        acknowledge: (_) async => ackCalls++,
      );

      expect(ackCalls, 0);
    });
  });

  group('acknowledgeTrophiesSafely', () {
    test('kegagalan ack tidak dilempar', () async {
      final useCase = _MockAckUseCase();
      when(() => useCase(any())).thenThrow(StateError('jaringan putus'));

      await expectLater(
        acknowledgeTrophiesSafely(useCase, ['first_pro_member']),
        completes,
      );
    });
  });

  group('jalur verifikasi sukses -> listener akar', () {
    test(
      'kode dipublikasikan lewat stream lalu di-ack setelah carousel ditutup',
      () async {
        final repository = FakeEntitlementRepository(
          entitlement: proEntitlement,
        );
        final cubit = buildEntitlementCubit(repository);
        addTearDown(cubit.close);

        await cubit.start(language: 'id');
        final firstCodes = cubit.newlyUnlockedCodes.first;
        cubit.publishNewlyUnlocked(['first_pro_member']);
        final codes = await firstCodes;
        expect(codes, ['first_pro_member']);

        // State tidak dinaikkan derajatnya hanya karena ada badge.
        expect(cubit.state, isA<EntitlementLoaded>());

        final presented = <List<String>>[];
        await _runRootListener(repository, codes, onPresent: presented.add);

        expect(presented, [
          ['first_pro_member'],
        ]);
        expect(repository.acknowledgedCodes, [
          ['first_pro_member'],
        ]);
      },
    );

    test(
      'kode supporter_qurafy tampil dan di-ack seperti trophy lain',
      () async {
        final repository = FakeEntitlementRepository(
          entitlement: proEntitlement,
        );
        final cubit = buildEntitlementCubit(repository);
        addTearDown(cubit.close);

        await cubit.start(language: 'id');
        final firstCodes = cubit.newlyUnlockedCodes.first;
        cubit.publishNewlyUnlocked(['supporter_qurafy']);
        final codes = await firstCodes;

        final presented = <List<String>>[];
        await _runRootListener(repository, codes, onPresent: presented.add);

        expect(presented, [
          ['supporter_qurafy'],
        ]);
        expect(repository.acknowledgedCodes, [
          ['supporter_qurafy'],
        ]);
      },
    );

    test(
      'kode tidak mengarang Pro saat entitlement belum terkonfirmasi',
      () async {
        final repository = FakeEntitlementRepository();
        final cubit = buildEntitlementCubit(repository);
        addTearDown(cubit.close);

        await cubit.start(language: 'id');
        final emitted = cubit.newlyUnlockedCodes.first;
        cubit.publishNewlyUnlocked(['first_pro_member']);
        await emitted;

        expect(cubit.state.entitlementOrNull, freeEntitlement);
        expect(cubit.state.isPro, isFalse);
      },
    );

    test('daftar kosong tidak mengirim stream', () async {
      final repository = FakeEntitlementRepository();
      final cubit = buildEntitlementCubit(repository);
      addTearDown(cubit.close);

      await cubit.start(language: 'id');
      final before = cubit.state;
      cubit.publishNewlyUnlocked(const []);

      expect(identical(cubit.state, before), isTrue);
      await expectLater(
        cubit.newlyUnlockedCodes.first.timeout(
          const Duration(milliseconds: 50),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });

    test(
      'kode yang datang lagi tidak tampil dua kali dan tidak di-ack dua kali',
      () async {
        final repository = FakeEntitlementRepository(
          entitlement: proEntitlement,
        );
        final cubit = buildEntitlementCubit(repository);
        addTearDown(cubit.close);

        await cubit.start(language: 'id');
        var presented = 0;
        await _runRootListener(repository, const [
          'first_pro_member',
        ], onPresent: (_) => presented++);
        expect(presented, 1);
        expect(repository.acknowledgedCodes.length, 1);

        // Fetch berikutnya masih membawa kode yang sama (ack belum sampai).
        repository.newlyUnlocked = ['first_pro_member'];
        await cubit.refreshNow(language: 'id');

        await _runRootListenerState(
          repository,
          cubit.state,
          onPresent: (_) => presented++,
        );

        expect(presented, 1);
        expect(repository.acknowledgedCodes.length, 1);
      },
    );

    test(
      'sesi baru tidak menampilkan lagi saat server tidak mengirim kode',
      () async {
        final repository = FakeEntitlementRepository(
          entitlement: proEntitlement,
        );
        final cubit = buildEntitlementCubit(repository);
        addTearDown(cubit.close);

        await cubit.start(language: 'id');
        var presented = 0;
        await _runRootListener(repository, const [
          'first_pro_member',
        ], onPresent: (_) => presented++);
        expect(repository.acknowledgedCodes.length, 1);

        EntitlementTrophyPresenter.reset();
        repository.newlyUnlocked = const [];
        await cubit.refreshNow(language: 'id');

        expect(cubit.state.newlyUnlockedOrEmpty, isEmpty);
        await _runRootListenerState(
          repository,
          cubit.state,
          onPresent: (_) => presented++,
        );

        expect(presented, 1);
        expect(repository.acknowledgedCodes.length, 1);
      },
    );
  });

  group('cache tidak naik derajat karena badge', () {
    test(
      'cache Pro + server Free tetap menampilkan promo setelah publish',
      () async {
        final now = DateTime.now().toUtc();
        final repository =
            FakeEntitlementRepository(entitlement: freeEntitlement)
              ..cache['user-1'] = CachedEntitlement(
                entitlement: proEntitlement,
                cachedAt: now,
                freshUntil: now.add(const Duration(days: 1)),
              );
        final cubit = buildEntitlementCubit(repository);
        addTearDown(cubit.close);

        await cubit.start(language: 'id');
        cubit.publishNewlyUnlocked(['first_pro_member']);

        expect(cubit.state.entitlementOrNull?.isPro, isFalse);
        expect(
          AppRouter.destinationAfterAuth(cubit.state),
          AppRouter.proPromotionPath,
        );
      },
    );
  });
}
