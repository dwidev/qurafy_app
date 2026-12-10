import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_state.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/pro_promotion_page.dart';
import 'package:qurafy_app/features/subscription/presentation/pro_promo_gate.dart';

import '../../features/subscription/helpers/entitlement_test_helpers.dart';
import '../../helpers/test_locale_cubit.dart';
import '../../support/localized_test_app.dart';

class MockSubscriptionPlansCubit extends Mock
    implements SubscriptionPlansCubit {}

class MockPurchaseCubit extends Mock implements PurchaseCubit {}

const _startPath = '/mulai';

void main() {
  late MockSubscriptionPlansCubit plansCubit;
  late StreamController<SubscriptionPlansState> plansStream;
  late MockPurchaseCubit purchaseCubit;

  setUp(() {
    plansCubit = MockSubscriptionPlansCubit();
    plansStream = StreamController<SubscriptionPlansState>.broadcast();
    when(() => plansCubit.load(any())).thenAnswer((_) async {});
    when(() => plansCubit.close()).thenAnswer((_) async {});
    when(() => plansCubit.state).thenReturn(const SubscriptionPlansLoaded([]));
    when(() => plansCubit.stream).thenAnswer((_) => plansStream.stream);
    getIt.registerFactory<SubscriptionPlansCubit>(() => plansCubit);

    // Halaman promo membuat PurchaseCubit dari DI; rute ini tidak menguji
    // pembelian, jadi cukup stub yang tidak menyentuh toko.
    purchaseCubit = MockPurchaseCubit();
    when(() => purchaseCubit.state).thenReturn(const PurchaseState());
    when(() => purchaseCubit.stream)
        .thenAnswer((_) => const Stream<PurchaseState>.empty());
    when(() => purchaseCubit.close()).thenAnswer((_) async {});
    when(() => purchaseCubit.loadProducts(any())).thenAnswer((_) async {});
    when(() => purchaseCubit.productFor(any())).thenReturn(null);
    getIt.registerFactory<PurchaseCubit>(() => purchaseCubit);
    // DI tetap mendaftarkan factory yang membuat instance **baru** tiap
    // dipanggil, seperti produksi. Halaman harus memakai cubit akar, bukan ini.
    getIt.registerFactory<EntitlementCubit>(
      () => buildEntitlementCubit(FakeEntitlementRepository()),
    );
  });

  tearDown(() async {
    await plansStream.close();
    if (getIt.isRegistered<SubscriptionPlansCubit>()) {
      getIt.unregister<SubscriptionPlansCubit>();
    }
    if (getIt.isRegistered<EntitlementCubit>()) {
      getIt.unregister<EntitlementCubit>();
    }
    if (getIt.isRegistered<PurchaseCubit>()) {
      getIt.unregister<PurchaseCubit>();
    }
  });

  Widget appWithRouter({
    required EntitlementCubit rootCubit,
    String initialLocation = AppRouter.proPromotionPath,
  }) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: AppRouter.proPromotionPath,
          pageBuilder: (context, state) => AppRouter.buildProPromotionPage(
            pageKey: state.pageKey,
            child: const ProPromotionPage(),
          ),
        ),
        GoRoute(
          path: AppRouter.dashboardPath,
          builder: (_, _) => const Scaffold(body: Text('HALAMAN_BERANDA')),
        ),
        GoRoute(
          path: _startPath,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final entitlement = await resolvedEntitlementForPromotion(
                  rootCubit,
                  language: 'id',
                );
                if (!context.mounted) return;
                context.go(AppRouter.destinationAfterAuth(entitlement));
              },
              child: const Text('LEWATI_GERBANG'),
            ),
          ),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<EntitlementCubit>.value(value: rootCubit),
        BlocProvider<LocaleCubit>.value(value: buildTestLocaleCubit()),
      ],
      child: localizedTestApp(null, routerConfig: router),
    );
  }

  /// Menunggu gerbang dan transisi halaman promo selesai.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<EntitlementCubit> resolvedCubit(
    FakeEntitlementRepository repository,
  ) async {
    final cubit = buildEntitlementCubit(repository);
    await cubit.start(language: 'id');
    return cubit;
  }

  Future<EntitlementCubit> errorCubit() async {
    final repository = FakeEntitlementRepository()..serverDown = true;
    final cubit = buildEntitlementCubit(repository);
    await cubit.start(language: 'id');
    return cubit;
  }

  Future<EntitlementCubit> cachedProCubit({required bool fresh}) async {
    final now = DateTime.now().toUtc();
    final repository = FakeEntitlementRepository()
      ..cache['user-1'] = CachedEntitlement(
        entitlement: proEntitlement,
        cachedAt: now,
        freshUntil: fresh
            ? now.add(const Duration(days: 1))
            : now.subtract(const Duration(days: 1)),
      );
    if (!fresh) {
      repository.serverDown = true;
    } else {
      // Cache hanya untuk paint; server tetap penentu. Untuk menguji Pro
      // terkonfirmasi, server juga menjawab Pro.
      repository.entitlement = proEntitlement;
    }
    return resolvedCubit(repository);
  }

  testWidgets(
    'setelah gerbang memutuskan Gratis, rute promo benar-benar merender halaman',
    (tester) async {
      final rootCubit = buildEntitlementCubit(
        FakeEntitlementRepository(entitlement: freeEntitlement),
      );

      await tester.pumpWidget(
        appWithRouter(rootCubit: rootCubit, initialLocation: _startPath),
      );
      await settle(tester);

      await tester.tap(find.text('LEWATI_GERBANG'));
      await settle(tester);

      expect(find.byType(ProPromotionPage), findsOneWidget);
      expect(find.text('HALAMAN_BERANDA'), findsNothing);
    },
  );

  testWidgets('deep link promo untuk pengguna Pro dialihkan ke beranda', (
    tester,
  ) async {
    final rootCubit = await resolvedCubit(
      FakeEntitlementRepository(entitlement: proEntitlement),
    );

    await tester.pumpWidget(appWithRouter(rootCubit: rootCubit));
    await settle(tester);

    expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
    expect(find.byType(ProPromotionPage), findsNothing);
  });

  testWidgets('Pro dari cache maupun basi tetap dialihkan ke beranda', (
    tester,
  ) async {
    for (final fresh in [true, false]) {
      final rootCubit = await cachedProCubit(fresh: fresh);

      await tester.pumpWidget(appWithRouter(rootCubit: rootCubit));
      await settle(tester);

      expect(
        find.text('HALAMAN_BERANDA'),
        findsOneWidget,
        reason: 'cache fresh: $fresh',
      );
      expect(find.byType(ProPromotionPage), findsNothing);

      // Lepas pohon agar iterasi berikutnya mulai dari nol.
      await tester.pumpWidget(const SizedBox.shrink());
      await rootCubit.close();
    }
  });

  testWidgets(
    'cache Pro yang segar tidak menang bila server menyatakan Gratis',
    (tester) async {
      final now = DateTime.now().toUtc();
      final repository = FakeEntitlementRepository(entitlement: freeEntitlement)
        ..cache['user-1'] = CachedEntitlement(
          entitlement: proEntitlement,
          cachedAt: now,
          freshUntil: now.add(const Duration(days: 1)),
        );
      final rootCubit = await resolvedCubit(repository);

      await tester.pumpWidget(appWithRouter(rootCubit: rootCubit));
      await settle(tester);

      // Server adalah penentu: pengguna Gratis melihat promo, bukan beranda.
      expect(find.byType(ProPromotionPage), findsOneWidget);
      expect(find.text('HALAMAN_BERANDA'), findsNothing);
      await rootCubit.close();
    },
  );

  testWidgets(
    'deep link promo saat status gagal dimuat: halaman promo tampil',
    (tester) async {
      final rootCubit = await errorCubit();

      await tester.pumpWidget(appWithRouter(rootCubit: rootCubit));
      await settle(tester);

      expect(find.byType(ProPromotionPage), findsOneWidget);
      expect(find.text('HALAMAN_BERANDA'), findsNothing);
    },
  );

  testWidgets('deep link promo saat status belum pasti: halaman promo tampil', (
    tester,
  ) async {
    final rootCubit = buildEntitlementCubit(FakeEntitlementRepository());

    await tester.pumpWidget(appWithRouter(rootCubit: rootCubit));
    await settle(tester);

    expect(find.byType(ProPromotionPage), findsOneWidget);
    expect(find.text('HALAMAN_BERANDA'), findsNothing);
  });
}
