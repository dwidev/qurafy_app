import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/auth/presentation/pages/login_page.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_gate_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_gate_state.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

import '../../../../helpers/test_locale_cubit.dart';
import '../../../../support/localized_test_app.dart';
import '../../../subscription/helpers/entitlement_test_helpers.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// Gate onboarding yang langsung menyatakan izin lokasi tidak perlu ditampilkan,
/// supaya test ini hanya menguji keputusan promo-versus-beranda.
class _FakeOnboardingGateCubit extends Cubit<OnboardingGateState>
    implements OnboardingGateCubit {
  _FakeOnboardingGateCubit() : super(const OnboardingGateInitial());

  @override
  Future<void> resolve() async =>
      emit(const OnboardingGateResolved(showLocationPermission: false));

  @override
  Future<void> complete() async {}
}

/// Server yang tidak pernah menjawab — menguji batas tunggu gerbang promo.
class _HangingEntitlementRepository extends FakeEntitlementRepository {
  final Completer<void> _never = Completer<void>();

  @override
  Future<Entitlement> getEntitlements() async {
    await _never.future;
    return super.getEntitlements();
  }
}

void main() {
  late MockAuthBloc authBloc;
  late _FakeOnboardingGateCubit gateCubit;

  setUp(() {
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(const Unauthenticated());
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());

    gateCubit = _FakeOnboardingGateCubit();
    getIt.registerFactory<OnboardingGateCubit>(() => gateCubit);
    getIt.registerFactory<LocaleCubit>(buildTestLocaleCubit);
  });

  tearDown(() async {
    if (getIt.isRegistered<OnboardingGateCubit>()) {
      getIt.unregister<OnboardingGateCubit>();
    }
    if (getIt.isRegistered<LocaleCubit>()) {
      getIt.unregister<LocaleCubit>();
    }
    if (getIt.isRegistered<EntitlementCubit>()) {
      getIt.unregister<EntitlementCubit>();
    }
  });

  /// Membangun [EntitlementCubit] nyata dengan status awal [EntitlementInitial]
  /// sampai test memanggil `start()`. Cubit ini dipasang sebagai provider akar,
  /// bukan lewat DI: halaman harus memakai instance yang sama dengan gerbang.
  EntitlementCubit buildEntitlementForTest(
    Entitlement entitlement, {
    FakeEntitlementRepository? repository,
  }) {
    return buildEntitlementCubit(
      repository ?? FakeEntitlementRepository(entitlement: entitlement),
    );
  }

  Widget appWithRouter(GoRouter router, EntitlementCubit entitlementCubit) =>
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
        ],
        child: localizedTestApp(
          null,
          routerConfig: router,
          theme: QurafyTheme.light,
        ),
      );

  GoRouter buildRouter() => GoRouter(
    initialLocation: AppRouter.loginPath,
    routes: [
      GoRoute(path: AppRouter.loginPath, builder: (_, _) => const LoginPage()),
      GoRoute(
        path: AppRouter.proPromotionPath,
        builder: (_, _) => const Scaffold(body: Text('HALAMAN_PROMO')),
      ),
      GoRoute(
        path: AppRouter.dashboardPath,
        builder: (_, _) => const Scaffold(body: Text('HALAMAN_BERANDA')),
      ),
      GoRoute(
        path: AppRouter.locationPermissionPath,
        builder: (_, _) => const Scaffold(body: Text('HALAMAN_IZIN_LOKASI')),
      ),
    ],
  );

  /// Menyelesaikan login: gate onboarding selesai, lalu listener LoginPage
  /// memilih tujuan berikutnya.
  Future<void> completeLogin(WidgetTester tester) async {
    await gateCubit.resolve();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('pengguna Pro langsung ke beranda, promo tidak tampil', (
    tester,
  ) async {
    final entitlementCubit = buildEntitlementForTest(proEntitlement);
    await entitlementCubit.start(language: 'id');

    await tester.pumpWidget(appWithRouter(buildRouter(), entitlementCubit));
    await tester.pump();
    await completeLogin(tester);

    expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
    expect(find.text('HALAMAN_PROMO'), findsNothing);
  });

  testWidgets('pengguna Gratis terkonfirmasi melihat promo', (tester) async {
    final entitlementCubit = buildEntitlementForTest(freeEntitlement);
    await entitlementCubit.start(language: 'id');

    await tester.pumpWidget(appWithRouter(buildRouter(), entitlementCubit));
    await tester.pump();
    await completeLogin(tester);

    expect(find.text('HALAMAN_PROMO'), findsOneWidget);
    expect(find.text('HALAMAN_BERANDA'), findsNothing);
  });

  testWidgets('status belum pasti (Initial) lalu Gratis: promo tampil', (
    tester,
  ) async {
    final entitlementCubit = buildEntitlementForTest(
      freeEntitlement,
    ); // sengaja tanpa start()

    await tester.pumpWidget(appWithRouter(buildRouter(), entitlementCubit));
    await tester.pump();
    await completeLogin(tester);

    expect(find.text('HALAMAN_PROMO'), findsOneWidget);
    expect(find.text('HALAMAN_BERANDA'), findsNothing);
  });

  testWidgets(
    'status belum pasti (Initial) lalu Pro: beranda, promo dilewati',
    (tester) async {
      final entitlementCubit = buildEntitlementForTest(
        proEntitlement,
      ); // sengaja tanpa start()

      await tester.pumpWidget(appWithRouter(buildRouter(), entitlementCubit));
      await tester.pump();
      await completeLogin(tester);

      expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
      expect(find.text('HALAMAN_PROMO'), findsNothing);
    },
  );

  testWidgets('status tetap belum pasti: promo setelah batas tunggu', (
    tester,
  ) async {
    final entitlementCubit = buildEntitlementForTest(
      freeEntitlement,
      repository: _HangingEntitlementRepository(),
    );

    await tester.pumpWidget(appWithRouter(buildRouter(), entitlementCubit));
    await tester.pump();
    await gateCubit.resolve();
    await tester.pump();
    // Masih menunggu, navigasi belum diputuskan.
    await tester.pump(const Duration(milliseconds: 500));
    // Lewat 1200 ms: promo ditampilkan tanpa menggantung.
    await tester.pump(const Duration(milliseconds: 800));
    // Navigasi terjadi tepat saat batas tunggu lewat; satu frame lagi untuk
    // membangun tujuan berikutnya.
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('HALAMAN_PROMO'), findsOneWidget);
    expect(find.text('HALAMAN_BERANDA'), findsNothing);
  });
}
