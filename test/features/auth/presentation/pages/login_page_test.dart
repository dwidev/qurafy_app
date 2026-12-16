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
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/auth/presentation/pages/login_page.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_profile_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_profile_state.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

import '../../../../helpers/test_locale_cubit.dart';
import '../../../../support/localized_test_app.dart';
import '../../../subscription/helpers/entitlement_test_helpers.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockOnboardingProfileCubit extends Mock
    implements OnboardingProfileCubit {}

/// Server yang tidak pernah menjawab — menguji batas tunggu gerbang promo.
class _HangingEntitlementRepository extends FakeEntitlementRepository {
  final Completer<void> _never = Completer<void>();

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    await _never.future;
    return super.getEntitlements();
  }
}

void main() {
  late MockAuthBloc authBloc;

  setUp(() {
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const Authenticated(
        user: User(
          id: 'user-1',
          firebaseUid: 'firebase-1',
          name: 'Ahmad',
          email: 'test@qurafy.com',
        ),
      ),
    );
    when(() => authBloc.stream).thenAnswer(
      (_) => Stream.value(
        const Authenticated(
          user: User(
            id: 'user-1',
            firebaseUid: 'firebase-1',
            name: 'Ahmad',
            email: 'test@qurafy.com',
          ),
        ),
      ),
    );

    getIt.registerFactory<LocaleCubit>(buildTestLocaleCubit);
  });

  tearDown(() async {
    if (getIt.isRegistered<LocaleCubit>()) {
      getIt.unregister<LocaleCubit>();
    }
    if (getIt.isRegistered<EntitlementCubit>()) {
      getIt.unregister<EntitlementCubit>();
    }
    if (getIt.isRegistered<OnboardingProfileCubit>()) {
      getIt.unregister<OnboardingProfileCubit>();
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

  Widget appWithRouter(
    GoRouter router,
    EntitlementCubit entitlementCubit, {
    OnboardingProfileCubit? onboardingCubit,
  }) {
    final onboarding = onboardingCubit ?? MockOnboardingProfileCubit();
    when(() => onboarding.stream).thenAnswer((_) => const Stream.empty());
    when(() => onboarding.state).thenReturn(const OnboardingProfileState());
    if (onboardingCubit == null) {
      when(() => onboarding.checkIsDone()).thenAnswer((_) async => true);
      when(() => onboarding.skipOnboarding()).thenAnswer((_) async {});
      when(
        () => onboarding.saveProfile(
          gender: any(named: 'gender'),
          dailyTargetMinutes: any(named: 'dailyTargetMinutes'),
          haidPeriodLengthDays: any(named: 'haidPeriodLengthDays'),
        ),
      ).thenAnswer((_) async {});
    }
    return MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
          BlocProvider<OnboardingProfileCubit>.value(value: onboarding),
        ],
        child: localizedTestApp(
          null,
          routerConfig: router,
          theme: QurafyTheme.light,
        ),
      );
  }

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
    ],
  );

  /// Menyelesaikan login: gate onboarding selesai, lalu listener LoginPage
  /// memilih tujuan berikutnya.
  Future<void> completeLogin(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets(
    'onboarding profil tampil sekali setelah login lalu bisa dilewati',
    (tester) async {
      final entitlementCubit = buildEntitlementForTest(proEntitlement);
      await entitlementCubit.start(language: 'id');
      final onboardingCubit = MockOnboardingProfileCubit();
      when(() => onboardingCubit.checkIsDone()).thenAnswer((_) async => false);
      when(() => onboardingCubit.skipOnboarding()).thenAnswer((_) async {});
      getIt.registerSingleton<OnboardingProfileCubit>(onboardingCubit);

      await tester.pumpWidget(
        appWithRouter(
          buildRouter(),
          entitlementCubit,
          onboardingCubit: onboardingCubit,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(find.text('HALAMAN_BERANDA'), findsNothing);

      await tester.tap(find.text('Lewati'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('HALAMAN_BERANDA'), findsOneWidget);
      verify(() => onboardingCubit.checkIsDone()).called(1);
      verify(() => onboardingCubit.skipOnboarding()).called(1);
    },
  );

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
