import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';

import 'package:qurafy_app/features/subscription/domain/usecases/get_subscription_plans_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/subscription_plans_page.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/free_plan_card.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/plan_price_placeholder.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/subscription_plan_card.dart';

import '../../helpers/entitlement_test_helpers.dart';

/// Repository palsu: katalog & entitlement dikendalikan test, tanpa jaringan.
class _FakeRepository implements SubscriptionRepository {
  _FakeRepository({this.plans = const [], this.plansError, this.entitlement});

  /// Bisa diubah di tengah test untuk mensimulasikan pemulihan server.
  List<SubscriptionPlan> plans;
  Object? plansError;
  final Entitlement? entitlement;

  int getPlansCalls = 0;

  @override
  Future<List<SubscriptionPlan>> getPlans() async {
    getPlansCalls++;
    final error = plansError;
    if (error != null) throw error;
    return plans;
  }

  @override
  Future<Entitlement> getEntitlements() async =>
      entitlement ?? Entitlement.free;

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

/// Memasang fake repository ke DI, lalu membangun halaman seperti aslinya.
Future<_FakeRepository> _pump(
  WidgetTester tester, {
  List<SubscriptionPlan> plans = const [],
  Object? plansError,
  Entitlement? entitlement,
}) async {
  final repository = _FakeRepository(
    plans: plans,
    plansError: plansError,
    entitlement: entitlement,
  );

  final plansCubit = SubscriptionPlansCubit(
    GetSubscriptionPlansUseCase(repository),
  );

  /// Halaman membaca status lewat `EntitlementCubit`; use case asli dipakai
  /// supaya sekaligus menguji jalur simpan-cache setelah server menjawab.
  final entitlementCubit = buildEntitlementCubit(repository)..start();

  getIt.registerFactory<SubscriptionPlansCubit>(() => plansCubit);
  getIt.registerFactory<EntitlementCubit>(() => entitlementCubit);
  addTearDown(() {
    if (getIt.isRegistered<SubscriptionPlansCubit>()) {
      getIt.unregister<SubscriptionPlansCubit>();
    }
    if (getIt.isRegistered<EntitlementCubit>()) {
      getIt.unregister<EntitlementCubit>();
    }
  });

  await tester.pumpWidget(
    // Di aplikasi asli, EntitlementCubit disediakan di atas router; test
    // menyediakannya langsung agar halaman bisa dibangun seperti aslinya.
    BlocProvider<EntitlementCubit>.value(
      value: entitlementCubit,
      child: MaterialApp(
        theme: QurafyTheme.light,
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
    // Jumlah fitur ditentukan server dan bisa jauh lebih panjang dari enam
    // item hardcode sebelumnya — kartu wajib tetap bisa ditampilkan.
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

    // Tanpa exception = tidak ada overflow yang dilaporkan framework.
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
    expect(find.byType(SubscriptionPlanCard), findsOneWidget);
  });

  group('SubscriptionPlansPage katalog dari API', () {
    testWidgets('renders plan names coming from the server', (tester) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()]);

      // Desain carousel: kartu Pro dan Gratis ditampilkan berdampingan.
      expect(find.byType(SubscriptionPlanCard), findsWidgets);
      expect(find.byType(FreePlanCard), findsOneWidget);

      // Nama paket berasal dari server.
      expect(find.text('Qurafy Pro Tahunan'), findsWidgets);
      expect(find.text('Gratis'), findsWidgets);
    });

    testWidgets('renders feature items supplied by the server', (tester) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()]);

      // Fitur paket Pro yang sedang dipilih berasal dari server.
      expect(find.text('Jeda tanpa batas'), findsWidgets);
      expect(find.text('Durasi bebas'), findsWidgets);
    });

    testWidgets('does not show the hardcoded feature copy anymore', (
      tester,
    ) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan()]);

      // Copy lama dari daftar hardcode harus benar-benar hilang, supaya
      // teks server tidak diam-diam tertimpa string lokal.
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

      expect(find.text(kPlanPricePlaceholderNotice), findsWidgets);
      expect(
        find.text(kPlanPricePlaceholders[BillingPeriod.monthly]!),
        findsWidgets,
      );
    });

    testWidgets('free card shows active status bar, not a purchase button', (
      tester,
    ) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan()]);

      // Kartu Gratis tampil berdampingan di carousel.
      expect(find.byType(FreePlanCard), findsOneWidget);
      expect(find.text('Paket Aktif Saat Ini'), findsWidgets);

      final card = tester.widget<FreePlanCard>(find.byType(FreePlanCard));
      expect(card.plan.isFree, isTrue);
      expect(card.plan.isPurchasable, isFalse);
    });

    testWidgets('highlighted plan is the first paid carousel card', (
      tester,
    ) async {
      // Gratis paling kiri; di antara paket berbayar, unggulan (tahunan) tampil
      // lebih dulu daripada bulanan.
      await _pump(tester, plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()]);

      final card = tester.widget<SubscriptionPlanCard>(
        find.byType(SubscriptionPlanCard).first,
      );
      expect(card.plan.id, 'pro_yearly');
      expect(card.plan.highlighted, isTrue);
    });

    testWidgets('carousel shows dots indicator for each plan', (tester) async {
      await _pump(tester, plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()]);

      // Indikator posisi titik sesuai jumlah paket (3 paket = 3 titik)
      final dots = tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(Row),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(dots.length, greaterThanOrEqualTo(3));
    });

    testWidgets('empty catalog shows a message instead of blank cards', (
      tester,
    ) async {
      await _pump(tester, plans: const []);

      expect(find.text('Katalog belum tersedia'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.byType(SubscriptionPlanCard), findsNothing);
      expect(find.byType(FreePlanCard), findsNothing);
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

      expect(find.text('Gagal memuat paket'), findsOneWidget);
      expect(find.text('Server sedang sibuk'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('retry reloads the catalog and renders it', (tester) async {
      // Gagal dulu; setelah server pulih, "Coba lagi" harus memuat katalog.
      final repository = await _pump(
        tester,
        plansError: const ServerException(
          message: 'Server sedang sibuk',
          code: 'INTERNAL_ERROR',
          statusCode: 500,
        ),
      );
      expect(find.text('Gagal memuat paket'), findsOneWidget);
      expect(repository.getPlansCalls, 1);

      repository.plansError = null;
      repository.plans = [_freePlan(), _monthlyPlan()];

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(repository.getPlansCalls, 2);
      expect(find.text('Gagal memuat paket'), findsNothing);
      expect(find.byType(SubscriptionPlanCard), findsOneWidget);
      expect(find.text('Qurafy Pro Bulanan'), findsWidgets);
    });

    testWidgets('prefers the highlighted plan from the server', (tester) async {
      // Server menandai paket unggulan; itulah yang tampil lebih dulu.
      await _pump(tester, plans: [_freePlan(), _monthlyPlan(), _yearlyPlan()]);

      final card = tester.widget<SubscriptionPlanCard>(
        find.byType(SubscriptionPlanCard).first,
      );
      expect(card.plan.id, 'pro_yearly');
      expect(card.plan.highlighted, isTrue);
    });
  });
}
