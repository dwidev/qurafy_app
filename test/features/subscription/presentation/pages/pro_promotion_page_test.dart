import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_plan_surface.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/pro_promotion_page.dart';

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

    when(() => mockPlansCubit.load()).thenAnswer((_) async {});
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
      ],
    );

    return MaterialApp.router(
      theme: theme ?? QurafyTheme.light,
      routerConfig: router,
    );
  }

  testWidgets(
    'memakai wordmark editorial, daftar benefit server, ruang review jujur, dan QfPlanSurface',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.byType(QfQurafyProWordmark), findsOneWidget);
      expect(
        find.text('Jaga ritme khatam sendiri maupun bersama grup'),
        findsOneWidget,
      );
      expect(find.text('Jeda jadwal khatam tanpa batas kuota'), findsOneWidget);
      expect(find.text('Kelola grup Khatam Bareng'), findsOneWidget);
      expect(find.text('Cerita pembaca Qurafy'), findsOneWidget);
      expect(find.text('Contoh ruang ulasan'), findsOneWidget);
      expect(find.byType(QfPlanSurface), findsOneWidget);
      expect(find.widgetWithText(QfButton, 'Mulai Gratis'), findsOneWidget);
      expect(
        find.text('Teks mushaf, terjemahan, dan audio qari tetap gratis'),
        findsOneWidget,
      );
    },
  );

  testWidgets('CTA utama membuka halaman paket langganan', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    await tester.tap(find.text('Mulai Gratis'));
    await tester.pumpAndSettle();

    expect(find.text('HALAMAN_PAKET_PRO'), findsOneWidget);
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

  testWidgets('menampilkan state loading dengan keterangan teks yang jelas', (
    tester,
  ) async {
    when(() => mockPlansCubit.state)
        .thenReturn(const SubscriptionPlansLoading());

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Memuat rincian fitur Pro...'), findsOneWidget);
  });

  testWidgets(
    'menampilkan state error dan tombol Muat ulang memanggil load()',
    (tester) async {
      when(() => mockPlansCubit.state)
          .thenReturn(const SubscriptionPlansError('Koneksi terputus'));

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(
        find.text('Gagal memuat rincian fitur dari server'),
        findsOneWidget,
      );
      expect(find.text('Koneksi terputus'), findsWidgets);

      clearInteractions(mockPlansCubit);
      final retryBtn = find.text('Muat ulang').first;
      await tester.ensureVisible(retryBtn);
      await tester.pump();
      await tester.tap(retryBtn);
      await tester.pump();

      verify(() => mockPlansCubit.load()).called(1);
    },
  );

  testWidgets('menampilkan state kosong saat daftar paket kosong', (
    tester,
  ) async {
    when(() => mockPlansCubit.state)
        .thenReturn(const SubscriptionPlansLoaded([]));

    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Rincian paket belum tersedia'), findsOneWidget);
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

  testWidgets('ulasan tampil dengan bintang dalam gulir horizontal', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.byIcon(Icons.star_rounded), findsNWidgets(15));
    final horizontal = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    expect(horizontal, findsOneWidget);
  });

  testWidgets('menampilkan bacaan Support Qurafy', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    expect(find.text('Support Qurafy'), findsOneWidget);
    expect(
      find.textContaining('membangun Qurafy untuk semua muslim'),
      findsOneWidget,
    );
  });

  testWidgets('kartu paket bisa dipilih', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pump();

    final monthly = find.text('Qurafy Pro Bulanan');
    await tester.ensureVisible(monthly);
    await tester.pump();
    await tester.tap(monthly);
    await tester.pump();

    final semantics = tester.getSemantics(
      find.bySemanticsLabel(RegExp('Qurafy Pro Bulanan,')),
    );
    expect(semantics.flagsCollection.isSelected.toBoolOrNull(), isTrue);
  });
}
