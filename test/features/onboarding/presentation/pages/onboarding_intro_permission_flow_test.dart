import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/onboarding_permission_status.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_permission_repository.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_intro_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/pages/onboarding_intro_page.dart';
import 'package:qurafy_app/features/onboarding/presentation/widgets/onboarding_permission_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repositori izin tiruan untuk menguji alur penuh intro -> overlay -> login.
class _FlowPermissionRepository implements OnboardingPermissionRepository {
  OnboardingPermissionStatus locationStatus;
  OnboardingPermissionStatus notificationStatus;
  OnboardingPermissionStatus nextLocationResult;
  OnboardingPermissionStatus nextNotificationResult;

  int checkLocationCalls = 0;

  _FlowPermissionRepository({
    this.locationStatus = OnboardingPermissionStatus.notRequested,
    this.notificationStatus = OnboardingPermissionStatus.notRequested,
    this.nextLocationResult = OnboardingPermissionStatus.granted,
    this.nextNotificationResult = OnboardingPermissionStatus.granted,
  });

  @override
  Future<OnboardingPermissionStatus> checkLocationStatus() async {
    checkLocationCalls++;
    return locationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> checkNotificationStatus() async =>
      notificationStatus;

  @override
  Future<OnboardingPermissionStatus> requestLocation() async {
    locationStatus = nextLocationResult;
    return locationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> requestNotification() async {
    notificationStatus = nextNotificationResult;
    return notificationStatus;
  }

  @override
  Future<bool> openSystemSettings() async => true;
}

/// Menyiapkan GoRouter tiruan dengan rute intro dan login untuk uji navigasi.
GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: AppRouter.onboardingIntroPath,
    routes: [
      GoRoute(
        path: AppRouter.onboardingIntroPath,
        builder: (context, state) =>
            OnboardingIntroPage(onDone: () => context.go(AppRouter.loginPath)),
      ),
      GoRoute(
        path: AppRouter.loginPath,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('LOGIN_SCREEN_MARKER'))),
      ),
    ],
  );
}

/// Membungkus router dengan `disableAnimations: true` agar video player tidak
/// dipanggil pada lingkungan widget test dan CTA intro langsung siap ditekan.
Widget _buildFlowApp(GoRouter router) {
  return MaterialApp.router(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
  );
}

void main() {
  late OnboardingIntroCubit introCubit;

  Future<void> registerDependencies(_FlowPermissionRepository repo) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = QurafyPreferenceStore(prefs);
    introCubit = OnboardingIntroCubit(store);

    if (getIt.isRegistered<OnboardingIntroCubit>()) {
      await getIt.unregister<OnboardingIntroCubit>();
    }
    if (getIt.isRegistered<OnboardingPermissionCubit>()) {
      await getIt.unregister<OnboardingPermissionCubit>();
    }

    getIt.registerSingleton<OnboardingIntroCubit>(introCubit);
    getIt.registerFactory<OnboardingPermissionCubit>(
      () => OnboardingPermissionCubit(repo),
    );
  }

  tearDown(() async {
    if (getIt.isRegistered<OnboardingIntroCubit>()) {
      await getIt.unregister<OnboardingIntroCubit>();
    }
    if (getIt.isRegistered<OnboardingPermissionCubit>()) {
      await getIt.unregister<OnboardingPermissionCubit>();
    }
    await introCubit.close();
  });

  group('OnboardingIntroPage permission overlay flow', () {
    testWidgets(
      'navigates directly to login without overlay when both permissions are already granted',
      (tester) async {
        final repo = _FlowPermissionRepository(
          locationStatus: OnboardingPermissionStatus.granted,
          notificationStatus: OnboardingPermissionStatus.granted,
        );
        await registerDependencies(repo);
        final router = _buildRouter();

        await tester.pumpWidget(_buildFlowApp(router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lewati'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai Perjalanan'));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsNothing);
        expect(find.text('LOGIN_SCREEN_MARKER'), findsOneWidget);
        expect(introCubit.state, isTrue);
      },
    );

    testWidgets(
      'shows carousel overlay after Start Journey when permissions are incomplete, then navigates to login after Lanjut',
      (tester) async {
        final repo = _FlowPermissionRepository(
          locationStatus: OnboardingPermissionStatus.notRequested,
          notificationStatus: OnboardingPermissionStatus.notRequested,
          nextLocationResult: OnboardingPermissionStatus.granted,
          nextNotificationResult: OnboardingPermissionStatus.granted,
        );
        await registerDependencies(repo);
        final router = _buildRouter();

        await tester.pumpWidget(_buildFlowApp(router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lewati'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai Perjalanan'));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsOneWidget);
        expect(find.text('LOGIN_SCREEN_MARKER'), findsNothing);
        expect(repo.checkLocationCalls, 1);

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_primary_action')),
        );
        await tester.pumpAndSettle();

        expect(find.text('2/2'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_secondary_action')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_primary_action')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsNothing);
        expect(find.text('LOGIN_SCREEN_MARKER'), findsOneWidget);
        expect(introCubit.state, isTrue);
      },
    );

    testWidgets(
      'closing the overlay returns to the onboarding intro instead of login',
      (tester) async {
        final repo = _FlowPermissionRepository(
          locationStatus: OnboardingPermissionStatus.notRequested,
          notificationStatus: OnboardingPermissionStatus.notRequested,
        );
        await registerDependencies(repo);
        final router = _buildRouter();

        await tester.pumpWidget(_buildFlowApp(router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lewati'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai Perjalanan'));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_close')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsNothing);
        expect(find.text('LOGIN_SCREEN_MARKER'), findsNothing);
        expect(find.text('Mulai Perjalanan'), findsOneWidget);
      },
    );
  });
}
