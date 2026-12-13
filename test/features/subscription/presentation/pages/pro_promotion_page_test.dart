import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_plan_surface.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/legal/presentation/pages/legal_page.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_product.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_state.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/pro_promotion_page.dart';

import '../../../../helpers/test_locale_cubit.dart';
import '../../helpers/entitlement_test_helpers.dart';

class MockSubscriptionPlansCubit extends Mock
    implements SubscriptionPlansCubit {}

class MockPurchaseCubit extends Mock implements PurchaseCubit {}

const _yearlyProductId = 'pro_yearly_play';
const _monthlyProductId = 'pro_monthly_play';

const _samplePlans = <SubscriptionPlan>[
  SubscriptionPlan(
    id: 'pro_yearly',
    tier: 'pro',
    displayName: 'Qurafy Pro Tahunan',
    billingPeriod: BillingPeriod.yearly,
    productIds: {
      'play_store': _yearlyProductId,
      'ios': 'pro_yearly_ios',
      'android': 'pro_yearly_android',
    },
    features: ['unlimited_pause', 'group_khatam_host', 'analytics_history'],
    featureItems: [
      PlanFeatureItem(
        title: 'Jeda jadwal khatam tanpa batas kuota',
        subtitle: 'Geser target saat jadwal harian sedang padat',
      ),
      PlanFeatureItem(
        title: 'Kelola grup Khatam Bareng',
        subtitle: 'Bagi porsi bacaan dan pantau progres anggota',
      ),
      PlanFeatureItem(
        title: 'Rekap statistik lintas bulan',
        subtitle: 'Catatan konsistensi mingguan, bulanan, dan tahunan',
      ),
    ],
    sortOrder: 1,
    highlighted: true,
  ),
  SubscriptionPlan(
    id: 'pro_monthly',
    tier: 'pro',
    displayName: 'Qurafy Pro Bulanan',
    billingPeriod: BillingPeriod.monthly,
    productIds: {'play_store': _monthlyProductId, 'ios': 'pro_monthly_ios'},
    features: ['unlimited_pause'],
    featureItems: [PlanFeatureItem(title: 'Jeda jadwal khatam')],
    sortOrder: 2,
  ),
];

void main() {
  late MockSubscriptionPlansCubit mockPlansCubit;
  late StreamController<SubscriptionPlansState> stateController;
  late MockPurchaseCubit mockPurchaseCubit;
  late StreamController<PurchaseState> purchaseStateController;
  late EntitlementCubit entitlementCubit;
  late Map<String, BillingProduct> storeProducts;

  setUpAll(() {
    registerFallbackValue(const SubscriptionPlansInitial());
  });

  setUp(() {
    storeProducts = {
      _yearlyProductId: const BillingProduct(
        productId: _yearlyProductId,
        price: 'Rp199.000',
      ),
      _monthlyProductId: const BillingProduct(
        productId: _monthlyProductId,
        price: 'Rp29.000',
      ),
    };
    entitlementCubit = buildEntitlementCubit(FakeEntitlementRepository());

    mockPurchaseCubit = MockPurchaseCubit();
    purchaseStateController = StreamController<PurchaseState>.broadcast();
    when(() => mockPurchaseCubit.state).thenReturn(const PurchaseState());
    when(() => mockPurchaseCubit.stream)
        .thenAnswer((_) => purchaseStateController.stream);
    when(() => mockPurchaseCubit.close()).thenAnswer((_) async {});
    when(() => mockPurchaseCubit.buy(any())).thenAnswer((_) async {});
    when(() => mockPurchaseCubit.loadProducts(any())).thenAnswer((_) async {});
    when(() => mockPurchaseCubit.productFor(any())).thenAnswer((invocation) {
      final id = invocation.positionalArguments.first as String?;
      return storeProducts[id];
    });

    mockPlansCubit = MockSubscriptionPlansCubit();
    stateController = StreamController<SubscriptionPlansState>.broadcast();

    when(() => mockPlansCubit.load(any())).thenAnswer((_) async {});
    when(() => mockPlansCubit.close()).thenAnswer((_) async {});
    when(() => mockPlansCubit.state)
        .thenReturn(const SubscriptionPlansLoaded(_samplePlans));
    when(() => mockPlansCubit.stream).thenAnswer((_) => stateController.stream);

    if (getIt.isRegistered<SubscriptionPlansCubit>()) {
      getIt.unregister<SubscriptionPlansCubit>();
    }
    getIt.registerFactory<SubscriptionPlansCubit>(() => mockPlansCubit);

    if (getIt.isRegistered<PurchaseCubit>()) {
      getIt.unregister<PurchaseCubit>();
    }
    getIt.registerFactory<PurchaseCubit>(() => mockPurchaseCubit);
  });

  tearDown(() async {
    await stateController.close();
    await purchaseStateController.close();
    await entitlementCubit.close();
    if (getIt.isRegistered<SubscriptionPlansCubit>()) {
      getIt.unregister<SubscriptionPlansCubit>();
    }
    if (getIt.isRegistered<PurchaseCubit>()) {
      getIt.unregister<PurchaseCubit>();
    }
  });

  Widget buildTestWidget({
    VoidCallback? onDismiss,
    ThemeData? theme,
    List<ProAppReviewItem>? reviews,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.proPromotionPath,
      routes: [
        GoRoute(
          path: AppRouter.proPromotionPath,
          builder: (_, _) => ProPromotionPage(
            onDismiss: onDismiss,
            reviews: reviews ?? kPlaceholderAppReviews,
          ),
        ),
        GoRoute(
          path: AppRouter.subscriptionPlansPath,
          builder: (_, _) => const Scaffold(body: Text('HALAMAN_PAKET_PRO')),
        ),
        GoRoute(
          path: AppRouter.dashboardPath,
          builder: (_, _) => const Scaffold(body: Text('HALAMAN_BERANDA')),
        ),
        GoRoute(
          path: LegalPage.termsPath,
          builder: (_, _) => const Scaffold(body: Text('HALAMAN_SYARAT')),
        ),
        GoRoute(
          path: LegalPage.privacyPath,
          builder: (_, _) => const Scaffold(body: Text('HALAMAN_PRIVASI')),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>.value(value: buildTestLocaleCubit()),
        BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
      ],
      child: MaterialApp.router(
        locale: const Locale('id'),

        supportedLocales: AppLocalizations.supportedLocales,

        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: theme ?? QurafyTheme.light,
        routerConfig: router,
      ),
    );
  }

  testWidgets(
    'memakai wordmark editorial, kisi 9 fitur Pro (3x3), QfPlanSurface tunggal, dan catatan MR-21',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.byType(QfQurafyProWordmark), findsOneWidget);
      expect(
        find.text('Jaga ritme khatam sendiri maupun bersama grup'),
        findsOneWidget,
      );
      for (final label in const [
        'Jeda tanpa batas',
        'Khatam Bareng',
        'Analitik bacaan',
        'Rekap mingguan',
        'Pengingat cerdas',
        'Kustom jam',
        'Ekspor arsip CSV',
        'Gaya kartu share',
        'Audio latar',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.byType(QfPlanSurface), findsOneWidget);
      expect(
        find.widgetWithText(QfButton, 'Langganan Tahunan · Rp199.000'),
        findsOneWidget,
      );
      expect(
        find.text('Teks mushaf, terjemahan, dan audio qari tetap gratis'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SliverAppBar penuh memendek secara parallax dan menampilkan wordmark beserta subjudul saat digulir',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.byType(SliverAppBar), findsOneWidget);
      final sectionHeader = find.text('Yang terbuka di paket Pro');
      final initialSectionDy = tester.getTopLeft(sectionHeader).dy;

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -340));
      await tester.pump();

      expect(tester.getTopLeft(sectionHeader).dy, lessThan(initialSectionDy));
      expect(find.byType(QfQurafyProWordmark), findsOneWidget);
      expect(
        find.text('Jaga ritme khatam sendiri maupun bersama grup'),
        findsOneWidget,
      );
      expect(find.byTooltip('Nanti saja'), findsOneWidget);
    },
  );

  testWidgets('CTA utama memulai pembelian tanpa membuka halaman paket', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    await tester.tap(find.text('Langganan Tahunan · Rp199.000'));
    await tester.pump();

    verify(() => mockPurchaseCubit.buy(_yearlyProductId)).called(1);
    expect(find.text('HALAMAN_PAKET_PRO'), findsNothing);
    expect(find.textContaining('akan segera tersedia'), findsNothing);
  });

  testWidgets('CTA nonaktif selama pembelian berjalan', (tester) async {
    when(() => mockPurchaseCubit.state)
        .thenReturn(const PurchaseState(status: PurchaseStatus.purchasing));

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    final button = tester.widget<QfButton>(
      find.widgetWithText(QfButton, 'Langganan Tahunan · Rp199.000'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('CTA menampilkan subStoreUnavailable bila produk belum dimuat', (
    tester,
  ) async {
    storeProducts = {};

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    await tester.tap(find.text('Berlangganan Pro'));
    await tester.pump();

    verifyNever(() => mockPurchaseCubit.buy(any()));
    expect(
      find.text('Toko sedang tidak tersedia. Coba lagi nanti.'),
      findsOneWidget,
    );
  });

  testWidgets('harga kartu memakai harga dari Play bila tersedia', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Rp199.000'), findsOneWidget);
    expect(find.text('Rp29.000'), findsOneWidget);
  });

  testWidgets('badge trial hanya untuk produk trial dan akun yang eligible', (
    tester,
  ) async {
    storeProducts = {
      _yearlyProductId: const BillingProduct(
        productId: _yearlyProductId,
        price: 'Rp199.000',
        hasFreeTrial: true,
      ),
      _monthlyProductId: const BillingProduct(
        productId: _monthlyProductId,
        price: 'Rp29.000',
        hasFreeTrial: true,
      ),
    };

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Uji coba gratis'), findsNWidgets(2));
    expect(find.text('Coba gratis 7 hari'), findsOneWidget);
    for (final badge in tester.widgetList<Text>(find.text('Uji coba gratis'))) {
      expect(badge.style?.color, QurafyColors.dark.accent);
    }
    // Harga pembanding placeholder tidak boleh tampil saat trial.
    expect(find.textContaining('Rp349.000'), findsNothing);
    expect(find.textContaining('Rp59.000'), findsNothing);
  });

  testWidgets('satu produk tanpa trial mematikan badge dan CTA trial', (
    tester,
  ) async {
    storeProducts = {
      _yearlyProductId: const BillingProduct(
        productId: _yearlyProductId,
        price: 'Rp199.000',
        hasFreeTrial: true,
      ),
      _monthlyProductId: const BillingProduct(
        productId: _monthlyProductId,
        price: 'Rp29.000',
      ),
    };

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Uji coba gratis'), findsNothing);
    expect(find.text('Coba gratis 7 hari'), findsNothing);
    expect(find.text('Langganan Tahunan · Rp199.000'), findsOneWidget);
  });

  testWidgets('produk belum termuat mematikan trial', (tester) async {
    storeProducts = {};

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Uji coba gratis'), findsNothing);
    expect(find.text('Coba gratis 7 hari'), findsNothing);
    expect(find.text('Berlangganan Pro'), findsOneWidget);
  });

  testWidgets('ringkasan trial memakai harga Play dan periode paket terpilih', (
    tester,
  ) async {
    storeProducts = {
      _yearlyProductId: const BillingProduct(
        productId: _yearlyProductId,
        price: 'Rp199.000',
        hasFreeTrial: true,
      ),
      _monthlyProductId: const BillingProduct(
        productId: _monthlyProductId,
        price: 'Rp29.000',
        hasFreeTrial: true,
      ),
    };

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(
      find.text('Qurafy Pro Tahunan · Gratis 7 hari, lalu Rp199.000/tahun'),
      findsOneWidget,
    );

    final monthly = find.text('Bulanan');
    await tester.ensureVisible(monthly);
    await tester.pump();
    await tester.tap(monthly);
    await tester.pumpAndSettle();

    expect(
      find.text('Qurafy Pro Bulanan · Gratis 7 hari, lalu Rp29.000/bulan'),
      findsOneWidget,
    );
  });

  testWidgets('ringkasan non-trial menyebut tagihan mulai hari ini', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(
      find.text('Qurafy Pro Tahunan · Ditagih Rp199.000/tahun mulai hari ini'),
      findsOneWidget,
    );
  });

  testWidgets('ringkasan tidak tampil bila produk belum termuat', (
    tester,
  ) async {
    storeProducts = {};

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.textContaining('Ditagih'), findsNothing);
    expect(find.textContaining('Gratis 7 hari, lalu'), findsNothing);
  });

  testWidgets('label netral saat akun tidak lagi eligible untuk trial', (
    tester,
  ) async {
    storeProducts = {
      _yearlyProductId: const BillingProduct(
        productId: _yearlyProductId,
        price: 'Rp199.000',
        hasFreeTrial: true,
      ),
      _monthlyProductId: const BillingProduct(
        productId: _monthlyProductId,
        price: 'Rp29.000',
        hasFreeTrial: true,
      ),
    };
    entitlementCubit = buildEntitlementCubit(
      FakeEntitlementRepository(
        entitlement: const Entitlement(trialEligible: false),
      ),
    );
    await entitlementCubit.start(language: 'id');

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Coba gratis 7 hari'), findsNothing);
    expect(find.text('Langganan Tahunan · Rp199.000'), findsOneWidget);
    expect(find.text('Uji coba gratis'), findsNothing);
  });

  testWidgets('label CTA tanpa trial mengikuti paket bulanan', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    final monthly = find.text('Bulanan');
    await tester.ensureVisible(monthly);
    await tester.pump();
    await tester.tap(monthly);
    await tester.pumpAndSettle();

    expect(find.text('Langganan Bulanan · Rp29.000'), findsOneWidget);
    expect(find.text('Langganan Tahunan · Rp199.000'), findsNothing);
  });

  testWidgets('tanpa offer trial, label dan badge tetap netral', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Coba gratis 7 hari'), findsNothing);
    expect(find.text('Langganan Tahunan · Rp199.000'), findsOneWidget);
    expect(find.text('Uji coba gratis'), findsNothing);
  });

  testWidgets('purchase menandai produk dimuat saat katalog siap', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    stateController.add(const SubscriptionPlansLoaded(_samplePlans));
    await tester.pump();

    verify(
      () => mockPurchaseCubit.loadProducts(
        any(that: containsAll([_yearlyProductId, _monthlyProductId])),
      ),
    ).called(greaterThanOrEqualTo(1));
  });

  testWidgets('sukses tanpa lencana langsung menuju beranda', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    purchaseStateController.add(
      const PurchaseState(
        status: PurchaseStatus.success,
        entitlement: Entitlement.free,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
  });

  testWidgets('sukses dengan lencana tidak mem-publish kode dari halaman', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    purchaseStateController.add(
      const PurchaseState(
        status: PurchaseStatus.success,
        entitlement: Entitlement.free,
        newlyUnlocked: ['first_pro_member'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
    // Presentasi overlay milik reconciler; halaman tidak boleh publish ulang.
    expect(entitlementCubit.lastUnlockedCodes, isEmpty);
  });

  testWidgets('alreadyOwned menampilkan pesan dan aksi kelola Play', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    purchaseStateController.add(
      const PurchaseState(
        status: PurchaseStatus.alreadyOwned,
        alreadyOwnedProductId: _yearlyProductId,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Anda sudah berlangganan. Kelola melalui Google Play.'),
      findsOneWidget,
    );
    expect(find.text('Kelola di Google Play'), findsOneWidget);
    expect(find.text('HALAMAN_BERANDA'), findsNothing);
  });

  testWidgets('tombol Masuk ke Beranda menjalankan onDismiss', (tester) async {
    var dismissed = false;
    await tester.pumpWidget(
      buildTestWidget(
        onDismiss: () {
          dismissed = true;
        },
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Masuk ke Beranda'));
    await tester.pump();

    expect(dismissed, isTrue);
  });

  testWidgets(
    'tombol tutup (X) memiliki area sentuh >= 48dp dan menutup layar',
    (tester) async {
      var dismissed = false;
      await tester.pumpWidget(
        buildTestWidget(
          onDismiss: () {
            dismissed = true;
          },
        ),
      );
      await tester.pump();

      final closeBtn = find.byTooltip('Nanti saja');
      expect(tester.getSize(closeBtn).width, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(48.0));

      await tester.tap(closeBtn);
      await tester.pump();

      expect(dismissed, isTrue);
    },
  );

  testWidgets(
    'menampilkan state loading pemilih paket dengan keterangan teks yang jelas',
    (tester) async {
      when(() => mockPlansCubit.state)
          .thenReturn(const SubscriptionPlansLoading());

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text('Memuat pilihan paket...'), findsOneWidget);
    },
  );

  testWidgets(
    'menampilkan state error pemilih paket dan tombol Muat ulang memanggil load()',
    (tester) async {
      when(() => mockPlansCubit.state)
          .thenReturn(const SubscriptionPlansError('Koneksi terputus'));

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text('Paket belum dapat dimuat'), findsOneWidget);
      expect(find.text('Koneksi terputus'), findsOneWidget);

      clearInteractions(mockPlansCubit);
      final retryBtn = find.text('Muat ulang');
      await tester.ensureVisible(retryBtn);
      await tester.pump();
      await tester.tap(retryBtn);
      await tester.pump();

      verify(() => mockPlansCubit.load(any())).called(1);
    },
  );

  testWidgets('menampilkan state kosong saat daftar paket berbayar kosong', (
    tester,
  ) async {
    when(() => mockPlansCubit.state)
        .thenReturn(const SubscriptionPlansLoaded([]));

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Belum ada paket berbayar yang tersedia'), findsOneWidget);
  });

  testWidgets(
    'tidak meluber pada layar sempit 320px dan perbesaran teks 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320.0, 640.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320.0, 640.0),
            textScaler: TextScaler.linear(2.0),
          ),
          child: buildTestWidget(theme: QurafyTheme.dark),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('menampilkan bacaan Support Qurafy', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Support Qurafy'), findsOneWidget);
    expect(
      find.textContaining('membangun Qurafy untuk semua muslim'),
      findsOneWidget,
    );
  });

  testWidgets(
    'menampilkan kartu ulasan pembaca dengan bintang kuning dalam gulir horizontal',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text('Cerita pembaca Qurafy'), findsOneWidget);
      expect(find.text('Fahmi Dwi'), findsOneWidget);
      expect(find.text('Ahmad Fauzan'), findsOneWidget);
      expect(find.text('Nabila Rahma'), findsOneWidget);

      final stars = tester.widgetList<Icon>(find.byIcon(Icons.star_rounded));
      expect(stars, hasLength(15));
      expect(
        stars.every((icon) => icon.color == const Color(0xFFFACC15)),
        isTrue,
      );
    },
  );

  testWidgets(
    'sorotan tepi putih berpindah mengikuti kartu paket mana pun yang sedang dipilih',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text('Lebih hemat'), findsOneWidget);
      expect(find.text('Best value'), findsNothing);

      final yearlyCard = find.bySemanticsLabel(
        RegExp('Qurafy Pro Tahunan, Lebih hemat'),
      );
      final monthlyCard = find.bySemanticsLabel(RegExp('Qurafy Pro Bulanan,'));
      final monthly = find.text('Bulanan');
      await tester.ensureVisible(monthly);
      await tester.pump();

      expect(
        tester.getTopLeft(yearlyCard).dy,
        equals(tester.getTopLeft(monthlyCard).dy),
      );
      expect(
        tester.getTopLeft(yearlyCard).dx,
        lessThan(tester.getTopLeft(monthlyCard).dx),
      );

      BoxDecoration cardDecorationOf(Finder cardFinder) {
        final containers = find.descendant(
          of: cardFinder,
          matching: find.byType(AnimatedContainer),
        );
        final widget = tester.widget<AnimatedContainer>(containers.first);
        return widget.decoration! as BoxDecoration;
      }

      final initialYearlyBorder =
          (cardDecorationOf(yearlyCard).border! as Border).top.color;
      final initialMonthlyBorder =
          (cardDecorationOf(monthlyCard).border! as Border).top.color;
      expect(initialYearlyBorder, isNot(equals(initialMonthlyBorder)));

      await tester.tap(monthly);
      await tester.pumpAndSettle();

      final selectedMonthlyBorder =
          (cardDecorationOf(monthlyCard).border! as Border).top.color;
      final unselectedYearlyBorder =
          (cardDecorationOf(yearlyCard).border! as Border).top.color;

      expect(selectedMonthlyBorder, equals(initialYearlyBorder));
      expect(unselectedYearlyBorder, equals(initialMonthlyBorder));

      final semantics = tester.getSemantics(monthlyCard);
      expect(semantics.flagsCollection.isSelected.toBoolOrNull(), isTrue);
    },
  );

  testWidgets(
    'tautan Syarat & Ketentuan dan Kebijakan Privasi membuka rute legal',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      final termsBtn = find.text('Syarat & Ketentuan');
      await tester.ensureVisible(termsBtn);
      await tester.pump();
      await tester.tap(termsBtn);
      await tester.pumpAndSettle();

      expect(find.text('HALAMAN_SYARAT'), findsOneWidget);
    },
  );

  testWidgets(
    'transisi masuk rute proPromotionPath muncul dari bawah ke atas ala bottom sheet',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/start',
        routes: [
          GoRoute(
            path: '/start',
            builder: (context, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () => context.go(AppRouter.proPromotionPath),
                child: const Text('BUKA_PRO'),
              ),
            ),
          ),
          GoRoute(
            path: AppRouter.proPromotionPath,
            pageBuilder: (context, state) => AppRouter.buildProPromotionPage(
              pageKey: state.pageKey,
              child: const ProPromotionPage(),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<LocaleCubit>.value(
          value: buildTestLocaleCubit(),
          child: MaterialApp.router(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: QurafyTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('BUKA_PRO'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final pageTop = tester.getTopLeft(find.byType(ProPromotionPage)).dy;
      expect(pageTop, greaterThan(0.0));

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(ProPromotionPage)).dy, equals(0.0));
    },
  );
}
