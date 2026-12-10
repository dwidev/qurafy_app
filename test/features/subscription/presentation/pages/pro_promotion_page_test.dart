import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_plan_surface.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/legal/presentation/pages/legal_page.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/pro_promotion_page.dart';

import '../../../../helpers/test_locale_cubit.dart';

class MockSubscriptionPlansCubit extends Mock
    implements SubscriptionPlansCubit {}

const _samplePlans = <SubscriptionPlan>[
  SubscriptionPlan(
    id: 'pro_yearly',
    tier: 'pro',
    displayName: 'Qurafy Pro Tahunan',
    billingPeriod: BillingPeriod.yearly,
    productIds: {'ios': 'pro_yearly_ios', 'android': 'pro_yearly_android'},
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
    productIds: {'ios': 'pro_monthly_ios'},
    features: ['unlimited_pause'],
    featureItems: [PlanFeatureItem(title: 'Jeda jadwal khatam')],
    sortOrder: 2,
  ),
];

void main() {
  late MockSubscriptionPlansCubit mockPlansCubit;
  late StreamController<SubscriptionPlansState> stateController;

  setUpAll(() {
    registerFallbackValue(const SubscriptionPlansInitial());
  });

  setUp(() {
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
  });

  tearDown(() async {
    await stateController.close();
    if (getIt.isRegistered<SubscriptionPlansCubit>()) {
      getIt.unregister<SubscriptionPlansCubit>();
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

    return BlocProvider<LocaleCubit>.value(
      value: buildTestLocaleCubit(),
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
      expect(find.widgetWithText(QfButton, 'Mulai Gratis'), findsOneWidget);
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

  testWidgets('CTA utama membuka halaman paket langganan', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    await tester.tap(find.text('Mulai Gratis'));
    await tester.pumpAndSettle();

    expect(find.text('HALAMAN_PAKET_PRO'), findsOneWidget);
    expect(find.textContaining('akan segera tersedia'), findsNothing);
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
