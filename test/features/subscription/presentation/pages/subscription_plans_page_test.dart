import 'dart:async';

import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/subscription/data/datasources/verified_purchase_token_store.dart';
import 'package:qurafy_app/features/subscription/presentation/purchase_reconciler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_product.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/get_subscription_plans_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/subscription_plans_page.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/plan_price_placeholder.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/verify_purchase_use_case.dart';

import '../../helpers/entitlement_test_helpers.dart';
import '../../helpers/fake_billing_service.dart';
import '../../../../helpers/test_locale_cubit.dart';

/// Billing yang menahan hasil katalog produk sampai test melepaskannya.
class _DelayedBillingService extends FakeBillingService {
  final pending = Completer<List<BillingProduct>>();

  @override
  Future<List<BillingProduct>> queryProducts(Set<String> productIds) =>
      pending.future;
}

/// Repository palsu untuk menguji katalog dan entitlement tanpa jaringan.
class _FakeRepository implements SubscriptionRepository {
  @override
  Future<List<SubscriptionHistoryEntry>> getHistory({int limit = 20}) async =>
      const [];

  _FakeRepository({this.plans = const [], this.plansError, this.entitlement});

  List<SubscriptionPlan> plans;
  Object? plansError;
  final Entitlement? entitlement;
  VerifyPurchaseResult? verifyResult;

  int getPlansCalls = 0;
  int getEntitlementsCalls = 0;

  @override
  Future<List<SubscriptionPlan>> getPlans() async {
    getPlansCalls++;
    final error = plansError;
    if (error != null) throw error;
    return plans;
  }

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    getEntitlementsCalls++;
    return EntitlementSnapshot(entitlement: entitlement ?? Entitlement.free);
  }

  @override
  Future<void> acknowledgeEntitlementTrophies(List<String> codes) async {}

  @override
  Future<VerifyPurchaseResult> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  }) async =>
      verifyResult ?? (throw UnimplementedError('tidak dipakai di test ini'));

  @override
  Future<CachedEntitlement?> readCachedEntitlements(String userId) async =>
      null;

  @override
  Future<void> cacheEntitlements(
    String userId,
    Entitlement entitlement,
  ) async {}

  @override
  Future<void> clearCachedEntitlements(String userId) async {}

  @override
  Future<List<String>> cachedEntitlementUserIds() async => const [];
}

SubscriptionPlan _freePlan() => const SubscriptionPlan(
  id: 'free',
  tier: 'free',
  displayName: 'Gratis',
  featureItems: [
    PlanFeatureItem(title: 'Khatam tracker', subtitle: 'Satu rencana aktif'),
  ],
);

SubscriptionPlan _monthlyPlan() => const SubscriptionPlan(
  id: 'pro_monthly',
  tier: 'pro',
  displayName: 'Qurafy Pro Bulanan',
  billingPeriod: BillingPeriod.monthly,
  productIds: {'play_store': 'qurafy_pro_monthly'},
  featureItems: [
    PlanFeatureItem(title: 'Jeda tanpa batas', subtitle: 'Durasi bebas'),
  ],
  sortOrder: 1,
);

SubscriptionPlan _yearlyPlan() => const SubscriptionPlan(
  id: 'pro_yearly',
  tier: 'pro',
  displayName: 'Qurafy Pro Tahunan',
  billingPeriod: BillingPeriod.yearly,
  productIds: {'play_store': 'qurafy_pro_yearly'},
  featureItems: [
    PlanFeatureItem(title: 'Jeda tanpa batas', subtitle: 'Durasi bebas'),
  ],
  sortOrder: 2,
  highlighted: true,
);

/// Memasang fake repository ke DI, lalu membangun halaman dengan animasi nonaktif
/// agar `pumpAndSettle` langsung selesai pada pengontrol animasi trofi.
Future<_FakeRepository> _pump(
  WidgetTester tester, {
  List<SubscriptionPlan> plans = const [],
  Object? plansError,
  Entitlement? entitlement,
  FakeBillingService? billing,
}) async {
  final repository = _FakeRepository(
    plans: plans,
    plansError: plansError,
    entitlement: entitlement,
  );

  final plansCubit = SubscriptionPlansCubit(
    GetSubscriptionPlansUseCase(repository),
  );
  final entitlementCubit = buildEntitlementCubit(repository)
    ..start(language: 'id');
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storeBilling = billing ?? FakeBillingService();
  final reconciler = PurchaseReconciler(
    storeBilling,
    VerifyPurchaseUseCase(repository),
    VerifiedPurchaseTokenStore(QurafyPreferenceStore(prefs)),
    GetCurrentUserUseCase(FakeAuthRepository(user: testUser('user-1'))),
    coalesceWindow: Duration.zero,
  );
  await reconciler.start(applyEntitlement: (_) async {});
  final purchaseCubit = PurchaseCubit(
    storeBilling,
    reconciler,
    GetCurrentUserUseCase(FakeAuthRepository(user: testUser('user-1'))),
  );

  getIt.registerFactory<SubscriptionPlansCubit>(() => plansCubit);
  getIt.registerFactory<EntitlementCubit>(() => entitlementCubit);
  getIt.registerFactory<PurchaseCubit>(() => purchaseCubit);
  addTearDown(reconciler.dispose);
  addTearDown(() {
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

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
        BlocProvider<LocaleCubit>.value(value: buildTestLocaleCubit()),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const SubscriptionPlansPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('does not overflow on a 360px screen with many server features', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360.0, 640.0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manyFeatures = List.generate(
      14,
      (i) => PlanFeatureItem(
        title: 'Fitur panjang nomor ${i + 1} dari server',
        subtitle: 'Penjelasan pendukung yang juga cukup panjang',
      ),
    );

    await _pump(
      tester,
      plans: [
        _freePlan(),
        SubscriptionPlan(
          id: 'pro_monthly',
          tier: 'pro',
          displayName: 'Qurafy Pro Bulanan',
          billingPeriod: BillingPeriod.monthly,
          featureItems: manyFeatures,
          sortOrder: 1,
        ),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Qurafy Pro Bulanan'), findsOneWidget);
  });

  group('SubscriptionPlansPage katalog terpadu dari API', () {
    testWidgets(
      'renders exclusive Anggota Pro badge, unified features once, and side-by-side plans',
      (tester) async {
        await _pump(
          tester,
          plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
        );

        expect(find.text('Anggota Pro'), findsOneWidget);
        expect(find.text('Qurafy Pro Tahunan'), findsOneWidget);
        expect(find.text('Qurafy Pro Bulanan'), findsOneWidget);
        expect(find.text('Jeda tanpa batas'), findsOneWidget);
        expect(find.text('Durasi bebas'), findsOneWidget);

        final medalFinder = find.byType(QfProMedalBadge);
        expect(medalFinder, findsOneWidget);
        final trophyFinder = find.descendant(
          of: medalFinder,
          matching: find.byType(TrophyBadge),
        );
        expect(trophyFinder, findsOneWidget);
        final trophy = tester.widget<TrophyBadge>(trophyFinder);
        expect(trophy.shape, TrophyShape.sovereign);
        expect(trophy.tier, TrophyTier.legendary);
        expect(trophy.achieved, isTrue);
        expect(trophy.icon, LucideIcons.crown);
        expect(trophy.size, 54.0);

        final medalSize = tester.getSize(medalFinder);
        expect(medalSize.width, closeTo(54.0, 0.1));
        expect(medalSize.height, closeTo(54.0 * 60.0 / 52.0, 0.1));
      },
    );

    testWidgets('does not show the hardcoded feature copy anymore', (
      tester,
    ) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan()]);

      expect(
        find.text('Pengingat cerdas tilawah', skipOffstage: false),
        findsNothing,
      );
      expect(
        find.text('Ekspor riwayat ke CSV', skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('marks the placeholder price so it cannot pass as final', (
      tester,
    ) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan()]);

      expect(find.text(kPlanPricePlaceholderNotice), findsOneWidget);
      expect(
        find.text(kPlanPricePlaceholders[BillingPeriod.monthly]!),
        findsOneWidget,
      );
    });

    testWidgets(
      'free baseline strip is informative without a purchase button',
      (tester) async {
        await _pump(tester, plans: [_freePlan(), _monthlyPlan()]);

        expect(
          find.textContaining('Paket Gratis saat ini tetap gratis'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'selects highlighted yearly plan by default and updates sticky CTA on tap',
      (tester) async {
        await _pump(
          tester,
          plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
        );

        expect(find.text('Langganan Tahunan · Rp199.000'), findsOneWidget);

        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0.0, -350.0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Qurafy Pro Bulanan'));
        await tester.pumpAndSettle();

        expect(find.text('Langganan Bulanan · Rp29.000'), findsOneWidget);
      },
    );

    testWidgets('empty catalog shows a message instead of blank cards', (
      tester,
    ) async {
      await _pump(tester, plans: const []);

      expect(find.text('Katalog belum tersedia'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('failure shows the server message and a retry button', (
      tester,
    ) async {
      await _pump(
        tester,
        plansError: const ServerException(
          message: 'Server sedang sibuk',
          code: 'INTERNAL_ERROR',
          statusCode: 500,
        ),
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byType(SubscriptionPlansPage)),
      );
      expect(find.text(l10n.errorServerTitle), findsOneWidget);
      expect(find.text(l10n.errorServerSubtitle), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsOneWidget);
    });

    testWidgets('retry reloads the catalog and renders it', (tester) async {
      final repository = await _pump(
        tester,
        plansError: const ServerException(
          message: 'Server sedang sibuk',
          code: 'INTERNAL_ERROR',
          statusCode: 500,
        ),
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byType(SubscriptionPlansPage)),
      );
      expect(find.text(l10n.errorServerTitle), findsOneWidget);
      expect(repository.getPlansCalls, 1);

      repository.plansError = null;
      repository.plans = [_freePlan(), _monthlyPlan()];

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(repository.getPlansCalls, 2);
      expect(find.text(l10n.errorServerTitle), findsNothing);
      expect(find.text('Qurafy Pro Bulanan'), findsOneWidget);
    });

    testWidgets(
      'purchase success applies the verified entitlement without another GET',
      (tester) async {
        final billing = FakeBillingService();
        addTearDown(billing.dispose);
        final repository = await _pump(
          tester,
          plans: [_freePlan(), _monthlyPlan()],
          billing: billing,
        );
        repository.verifyResult = const VerifyPurchaseResult(
          entitlement: proEntitlement,
        );
        final entitlementCubit = getIt<EntitlementCubit>();
        expect(repository.getEntitlementsCalls, 1);

        billing.emit(
          const BillingPurchase(
            productId: 'qurafy_pro_monthly',
            status: BillingPurchaseStatus.purchased,
            purchaseToken: 'token-1',
            purchaseId: 'order-1',
          ),
        );
        await tester.pumpAndSettle();

        expect(entitlementCubit.state, isA<EntitlementLoaded>());
        expect(entitlementCubit.current.isPro, isTrue);
        expect(
          repository.getEntitlementsCalls,
          1,
          reason: 'entitlement dari verify dipakai, bukan GET ulang',
        );
      },
    );
  });
  testWidgets('produk yang sudah dimiliki menampilkan aksi kelola Play', (
    tester,
  ) async {
    final billing = FakeBillingService()
      ..products = const [
        BillingProduct(productId: 'qurafy_pro_monthly', price: 'Rp29.000'),
        BillingProduct(productId: 'qurafy_pro_yearly', price: 'Rp199.000'),
      ]
      ..ownedProductIds = const {'qurafy_pro_yearly'};

    await _pump(
      tester,
      plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
      billing: billing,
    );

    await tester.tap(find.text('Langganan Tahunan · Rp199.000'));
    await tester.pumpAndSettle();

    expect(billing.buyCalls, isEmpty);
    expect(
      find.text('Anda sudah berlangganan. Kelola melalui Google Play.'),
      findsOneWidget,
    );
    expect(find.text('Kelola di Google Play'), findsOneWidget);
  });

  group('gate trial tingkat halaman', () {
    List<BillingProduct> trialProducts({bool monthlyTrial = true}) => [
      BillingProduct(
        productId: 'qurafy_pro_monthly',
        price: 'Rp29.000',
        hasFreeTrial: monthlyTrial,
      ),
      const BillingProduct(
        productId: 'qurafy_pro_yearly',
        price: 'Rp199.000',
        hasFreeTrial: true,
      ),
    ];

    testWidgets('semua paket punya trial: badge di kedua kartu dan CTA trial', (
      tester,
    ) async {
      final billing = FakeBillingService()..products = trialProducts();

      await _pump(
        tester,
        plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
        billing: billing,
      );

      expect(find.text('Uji coba gratis'), findsNWidgets(2));
      expect(find.text('Coba gratis 7 hari'), findsOneWidget);
      expect(
        find.text('Qurafy Pro Tahunan · Gratis 7 hari, lalu Rp199.000/tahun'),
        findsOneWidget,
      );
      expect(find.textContaining('Rp349.000'), findsNothing);
      expect(find.textContaining('Rp59.000'), findsNothing);
      for (final badge in tester.widgetList<Text>(
        find.text('Uji coba gratis'),
      )) {
        expect(badge.style?.color, QurafyColors.dark.accent);
      }
    });

    testWidgets('tanpa trial: caption tagihan tampil dan harga coret kembali', (
      tester,
    ) async {
      final billing = FakeBillingService()
        ..products = trialProducts(monthlyTrial: false);

      await _pump(
        tester,
        plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
        billing: billing,
      );

      expect(
        find.text(
          'Qurafy Pro Tahunan · Ditagih Rp199.000/tahun mulai hari ini',
        ),
        findsOneWidget,
      );
      expect(find.text('Rp349.000'), findsOneWidget);
      expect(find.text('Rp59.000'), findsOneWidget);
    });

    testWidgets('satu paket tanpa trial: tidak ada badge atau CTA trial', (
      tester,
    ) async {
      final billing = FakeBillingService()
        ..products = trialProducts(monthlyTrial: false);

      await _pump(
        tester,
        plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
        billing: billing,
      );

      expect(find.text('Uji coba gratis'), findsNothing);
      expect(find.text('Coba gratis 7 hari'), findsNothing);
    });

    testWidgets('trial muncul setelah produk dimuat tanpa memilih paket lain', (
      tester,
    ) async {
      final billing = _DelayedBillingService();

      await _pump(
        tester,
        plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
        billing: billing,
      );

      expect(find.text('Uji coba gratis'), findsNothing);
      expect(find.textContaining('Gratis 7 hari, lalu'), findsNothing);

      billing.pending.complete(trialProducts());
      await tester.pumpAndSettle();

      expect(find.text('Uji coba gratis'), findsNWidgets(2));
      expect(
        find.text('Qurafy Pro Tahunan · Gratis 7 hari, lalu Rp199.000/tahun'),
        findsOneWidget,
      );
    });

    testWidgets('produk belum termuat: tidak ada trial', (tester) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()]);

      expect(find.text('Uji coba gratis'), findsNothing);
      expect(find.text('Coba gratis 7 hari'), findsNothing);
    });

    testWidgets(
      'akun tidak eligible: tidak ada trial walau semua punya offer',
      (tester) async {
        final billing = FakeBillingService()..products = trialProducts();

        await _pump(
          tester,
          plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()],
          billing: billing,
          entitlement: const Entitlement(trialEligible: false),
        );

        expect(find.text('Uji coba gratis'), findsNothing);
        expect(find.text('Coba gratis 7 hari'), findsNothing);
      },
    );
  });
}
