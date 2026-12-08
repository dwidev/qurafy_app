import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/pro_promotion_page.dart';

import '../../features/subscription/helpers/entitlement_test_helpers.dart';
import '../../helpers/test_locale_cubit.dart';
import '../../support/localized_test_app.dart';

class MockSubscriptionPlansCubit extends Mock
    implements SubscriptionPlansCubit {}

void main() {
  late MockSubscriptionPlansCubit plansCubit;
  late StreamController<SubscriptionPlansState> plansStream;

  setUp(() {
    plansCubit = MockSubscriptionPlansCubit();
    plansStream = StreamController<SubscriptionPlansState>.broadcast();
    when(() => plansCubit.load(any())).thenAnswer((_) async {});
    when(() => plansCubit.close()).thenAnswer((_) async {});
    when(() => plansCubit.state).thenReturn(const SubscriptionPlansLoaded([]));
    when(() => plansCubit.stream).thenAnswer((_) => plansStream.stream);
    getIt.registerFactory<SubscriptionPlansCubit>(() => plansCubit);
  });

  tearDown(() async {
    await plansStream.close();
    if (getIt.isRegistered<SubscriptionPlansCubit>()) {
      getIt.unregister<SubscriptionPlansCubit>();
    }
    if (getIt.isRegistered<EntitlementCubit>()) {
      getIt.unregister<EntitlementCubit>();
    }
  });

  /// Deep link langsung ke rute promo, memakai penjaga yang sama dengan route
  /// produksi (`AppRouter.proPromotionRedirect`).
  Widget appWithRouter() {
    final router = GoRouter(
      initialLocation: AppRouter.proPromotionPath,
      routes: [
        GoRoute(
          path: AppRouter.proPromotionPath,
          redirect: AppRouter.proPromotionRedirect,
          pageBuilder: (context, state) => AppRouter.buildProPromotionPage(
            pageKey: state.pageKey,
            child: const ProPromotionPage(),
          ),
        ),
        GoRoute(
          path: AppRouter.dashboardPath,
          builder: (_, _) => const Scaffold(body: Text('HALAMAN_BERANDA')),
        ),
      ],
    );

    return BlocProvider<LocaleCubit>.value(
      value: buildTestLocaleCubit(),
      child: localizedTestApp(null, routerConfig: router),
    );
  }

  Future<void> registerEntitlement(Entitlement entitlement) async {
    final cubit = buildEntitlementCubit(
      FakeEntitlementRepository(entitlement: entitlement),
    );
    getIt.registerFactory<EntitlementCubit>(() => cubit);
    await cubit.start(language: 'id');
  }

  testWidgets('deep link promo untuk pengguna Pro dialihkan ke beranda', (
    tester,
  ) async {
    await registerEntitlement(proEntitlement);

    await tester.pumpWidget(appWithRouter());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
    expect(find.byType(ProPromotionPage), findsNothing);
  });

  testWidgets('deep link promo untuk pengguna Gratis menampilkan halaman', (
    tester,
  ) async {
    await registerEntitlement(freeEntitlement);

    await tester.pumpWidget(appWithRouter());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ProPromotionPage), findsOneWidget);
    expect(find.text('HALAMAN_BERANDA'), findsNothing);
  });
}
