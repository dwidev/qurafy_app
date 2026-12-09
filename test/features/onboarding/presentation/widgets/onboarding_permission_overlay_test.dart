import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/onboarding_permission_status.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_permission_repository.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_state.dart';
import 'package:qurafy_app/features/onboarding/presentation/widgets/onboarding_permission_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Repositori izin tiruan untuk widget test overlay carousel.
class _RecordingPermissionRepository implements OnboardingPermissionRepository {
  OnboardingPermissionStatus locationStatus;
  OnboardingPermissionStatus notificationStatus;
  OnboardingPermissionStatus nextLocationResult;
  OnboardingPermissionStatus nextNotificationResult =
      OnboardingPermissionStatus.granted;

  int checkCalls = 0;
  int locationRequestCalls = 0;
  int notificationRequestCalls = 0;
  int openSettingsCalls = 0;

  Completer<OnboardingPermissionStatus>? locationCompleter;

  _RecordingPermissionRepository({
    this.locationStatus = OnboardingPermissionStatus.notRequested,
    this.notificationStatus = OnboardingPermissionStatus.notRequested,
    this.nextLocationResult = OnboardingPermissionStatus.granted,
  });

  @override
  Future<OnboardingPermissionStatus> checkLocationStatus() async {
    checkCalls++;
    return locationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> checkNotificationStatus() async {
    return notificationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> requestLocation() async {
    locationRequestCalls++;
    if (locationCompleter != null) {
      final result = await locationCompleter!.future;
      locationStatus = result;
      return result;
    }
    locationStatus = nextLocationResult;
    return locationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> requestNotification() async {
    notificationRequestCalls++;
    notificationStatus = nextNotificationResult;
    return notificationStatus;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCalls++;
    return true;
  }
}

/// Membungkus overlay dengan tema dan lokalisasi Indonesia untuk widget test.
Widget _buildTestApp({
  required OnboardingPermissionCubit cubit,
  ThemeData? theme,
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: theme ?? QurafyTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: BlocProvider<OnboardingPermissionCubit>.value(
        value: cubit,
        child: const OnboardingPermissionOverlay(),
      ),
    ),
  );
}

void main() {
  group('OnboardingPermissionOverlay', () {
    testWidgets(
      'displays location slide first, auto-advances to notifications on grant, and shows Lanjut when complete',
      (tester) async {
        final repo = _RecordingPermissionRepository();
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(_buildTestApp(cubit: cubit));
        await tester.pumpAndSettle();

        expect(find.text('Lokasi'), findsOneWidget);
        expect(find.text('1/2'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('onboarding_permission_finish_button')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_location_action')),
        );
        await tester.pumpAndSettle();

        expect(repo.locationRequestCalls, 1);
        expect(find.text('Notifikasi'), findsOneWidget);
        expect(find.text('2/2'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('onboarding_permission_finish_button')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(
            const ValueKey('onboarding_permission_notification_action'),
          ),
        );
        await tester.pumpAndSettle();

        expect(repo.notificationRequestCalls, 1);
        expect(
          find.byKey(const ValueKey('onboarding_permission_finish_button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_finish_button')),
        );
        await tester.pumpAndSettle();

        expect(cubit.state, isA<OnboardingPermissionDone>());

        await cubit.close();
      },
    );

    testWidgets(
      'denied location stays on slide 1 without advancing and keeps retry action',
      (tester) async {
        final repo = _RecordingPermissionRepository(
          nextLocationResult: OnboardingPermissionStatus.denied,
        );
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(_buildTestApp(cubit: cubit));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_location_action')),
        );
        await tester.pumpAndSettle();

        expect(find.text('1/2'), findsOneWidget);
        expect(find.text('Ditolak'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('onboarding_permission_location_action')),
          findsOneWidget,
        );

        await cubit.close();
      },
    );

    testWidgets(
      'supports free manual swipe forward and backward between slides',
      (tester) async {
        final repo = _RecordingPermissionRepository();
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(_buildTestApp(cubit: cubit));
        await tester.pumpAndSettle();

        expect(find.text('1/2'), findsOneWidget);

        await tester.drag(find.byType(PageView), const Offset(-350, 0));
        await tester.pumpAndSettle();

        expect(find.text('2/2'), findsOneWidget);
        expect(find.text('Notifikasi'), findsOneWidget);

        await tester.drag(find.byType(PageView), const Offset(350, 0));
        await tester.pumpAndSettle();

        expect(find.text('1/2'), findsOneWidget);
        expect(find.text('Lokasi'), findsOneWidget);

        await cubit.close();
      },
    );

    testWidgets(
      'permanently denied location shows Open Settings and Continue, advancing to slide 2 on Continue',
      (tester) async {
        final repo = _RecordingPermissionRepository(
          locationStatus: OnboardingPermissionStatus.permanentlyDenied,
          notificationStatus: OnboardingPermissionStatus.notRequested,
        );
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(_buildTestApp(cubit: cubit));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('onboarding_permission_location_settings')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('onboarding_permission_location_continue')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_location_settings')),
        );
        await tester.pumpAndSettle();
        expect(repo.openSettingsCalls, 1);

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_location_continue')),
        );
        await tester.pumpAndSettle();

        expect(find.text('2/2'), findsOneWidget);
        expect(find.text('Notifikasi'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('onboarding_permission_notification_skip')),
        );
        await tester.pumpAndSettle();

        expect(repo.notificationRequestCalls, 0);
        expect(
          find.byKey(const ValueKey('onboarding_permission_finish_button')),
          findsOneWidget,
        );

        await cubit.close();
      },
    );

    testWidgets(
      'prevents double request when tapping location button rapidly',
      (tester) async {
        final completer = Completer<OnboardingPermissionStatus>();
        final repo = _RecordingPermissionRepository()
          ..locationCompleter = completer;
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(_buildTestApp(cubit: cubit));
        await tester.pumpAndSettle();

        final buttonFinder = find.byKey(
          const ValueKey('onboarding_permission_location_action'),
        );
        await tester.tap(buttonFinder);
        await tester.pump();
        await tester.tap(buttonFinder);
        await tester.pump();

        expect(repo.locationRequestCalls, 1);

        completer.complete(OnboardingPermissionStatus.granted);
        await tester.pumpAndSettle();

        expect(find.text('2/2'), findsOneWidget);

        await cubit.close();
      },
    );

    testWidgets(
      'refreshes status on app resume and auto-advances when location is granted in system settings',
      (tester) async {
        final repo = _RecordingPermissionRepository(
          locationStatus: OnboardingPermissionStatus.permanentlyDenied,
          notificationStatus: OnboardingPermissionStatus.notRequested,
        );
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(_buildTestApp(cubit: cubit));
        await tester.pumpAndSettle();

        expect(find.text('1/2'), findsOneWidget);

        repo.locationStatus = OnboardingPermissionStatus.granted;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.text('2/2'), findsOneWidget);
        expect(find.text('Notifikasi'), findsOneWidget);

        await cubit.close();
      },
    );

    testWidgets(
      'cannot be dismissed by barrier tap and disables system back pop',
      (tester) async {
        final repo = _RecordingPermissionRepository();
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: QurafyTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        OnboardingPermissionOverlay.show(context, cubit: cubit),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsOneWidget);

        await tester.tapAt(const Offset(8, 8));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPermissionOverlay), findsOneWidget);
        final popScope = tester.widget<PopScope>(find.byType(PopScope).first);
        expect(popScope.canPop, isFalse);

        await cubit.close();
      },
    );

    for (final entry in [
      ('light', QurafyTheme.light),
      ('dark', QurafyTheme.dark),
    ]) {
      testWidgets(
        'holds anti-slop rules, AA typography, 44dp targets, and zero overflow at 320dp + textScale 1.3 (${entry.$1})',
        (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final repo = _RecordingPermissionRepository(
            locationStatus: OnboardingPermissionStatus.permanentlyDenied,
            notificationStatus: OnboardingPermissionStatus.notRequested,
          );
          final cubit = OnboardingPermissionCubit(repo);
          await cubit.checkBeforeContinue();

          await tester.pumpWidget(
            _buildTestApp(cubit: cubit, theme: entry.$2, textScale: 1.3),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);

          expect(find.byType(QfSurfaceCard), findsOneWidget);

          final primaryButtons = tester
              .widgetList<QfButton>(find.byType(QfButton))
              .where((button) => button.variant == QfButtonVariant.primary)
              .toList();
          expect(primaryButtons.length, lessThanOrEqualTo(1));

          for (final element in find.byType(QfButton).evaluate()) {
            final size = tester.getSize(find.byWidget(element.widget));
            expect(size.width, greaterThanOrEqualTo(44.0));
            expect(size.height, greaterThanOrEqualTo(44.0));
          }

          final hasGradient = tester
              .widgetList<DecoratedBox>(find.byType(DecoratedBox))
              .any((box) {
                final decoration = box.decoration;
                return decoration is BoxDecoration &&
                    decoration.gradient != null;
              });
          expect(hasGradient, isFalse);

          final fontSizes = <double>{};
          for (final text in tester.widgetList<Text>(find.byType(Text))) {
            final size = text.style?.fontSize;
            if (size != null) {
              expect(size, equals(size.truncateToDouble()));
              fontSizes.add(size);
            }
          }
          expect(fontSizes.length, lessThanOrEqualTo(3));

          await cubit.close();
        },
      );
    }
  });
}
