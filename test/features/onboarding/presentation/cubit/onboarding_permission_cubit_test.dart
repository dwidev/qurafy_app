import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/onboarding_permission_status.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_permission_repository.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_state.dart';

/// Repositori izin tiruan untuk menguji skenario cubit tanpa saluran platform.
class _FakePermissionRepository implements OnboardingPermissionRepository {
  OnboardingPermissionStatus locationStatus;
  OnboardingPermissionStatus notificationStatus;
  OnboardingPermissionStatus nextLocationResult;
  OnboardingPermissionStatus nextNotificationResult;

  int checkLocationCalls = 0;
  int checkNotificationCalls = 0;
  int requestLocationCalls = 0;
  int requestNotificationCalls = 0;
  int openSettingsCalls = 0;

  Completer<OnboardingPermissionStatus>? locationCompleter;
  Completer<OnboardingPermissionStatus>? notificationCompleter;
  Completer<bool>? openSettingsCompleter;

  _FakePermissionRepository({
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
  Future<OnboardingPermissionStatus> checkNotificationStatus() async {
    checkNotificationCalls++;
    return notificationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> requestLocation() async {
    requestLocationCalls++;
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
    requestNotificationCalls++;
    if (notificationCompleter != null) {
      final result = await notificationCompleter!.future;
      notificationStatus = result;
      return result;
    }
    notificationStatus = nextNotificationResult;
    return notificationStatus;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCalls++;
    if (openSettingsCompleter != null) {
      return openSettingsCompleter!.future;
    }
    return true;
  }
}

void main() {
  group('OnboardingPermissionCubit', () {
    test('checkBeforeContinue skips overlay and emits Done when all permissions are granted', () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.granted,
        notificationStatus: OnboardingPermissionStatus.granted,
      );
      final cubit = OnboardingPermissionCubit(repo);

      await cubit.checkBeforeContinue();

      expect(cubit.state, isA<OnboardingPermissionDone>());
      expect(repo.requestLocationCalls, 0);
      expect(repo.requestNotificationCalls, 0);

      await cubit.close();
    });

    test('checkBeforeContinue emits Ready at location slide when permissions are incomplete', () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.notRequested,
        notificationStatus: OnboardingPermissionStatus.notRequested,
      );
      final cubit = OnboardingPermissionCubit(repo);

      await cubit.checkBeforeContinue();

      expect(
        cubit.state,
        const OnboardingPermissionReady(
          locationStatus: OnboardingPermissionStatus.notRequested,
          notificationStatus: OnboardingPermissionStatus.notRequested,
          currentPage: OnboardingPermissionReady.locationSlideIndex,
        ),
      );

      await cubit.close();
    });

    test('checkBeforeContinue opens directly on notification slide when location is already granted', () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.granted,
        notificationStatus: OnboardingPermissionStatus.notRequested,
      );
      final cubit = OnboardingPermissionCubit(repo);

      await cubit.checkBeforeContinue();

      expect(
        cubit.state,
        const OnboardingPermissionReady(
          locationStatus: OnboardingPermissionStatus.granted,
          notificationStatus: OnboardingPermissionStatus.notRequested,
          currentPage: OnboardingPermissionReady.notificationSlideIndex,
        ),
      );

      await cubit.close();
    });

    test(
      'checkBeforeContinue ignores duplicate invocations so check runs once',
      () async {
        final repo = _FakePermissionRepository();
        final cubit = OnboardingPermissionCubit(repo);

        await Future.wait([
          cubit.checkBeforeContinue(),
          cubit.checkBeforeContinue(),
        ]);

        expect(repo.checkLocationCalls, 1);
        expect(repo.checkNotificationCalls, 1);

        await cubit.close();
      },
    );

    test(
      'requestLocation auto-advances to notification slide when granted',
      () async {
        final repo = _FakePermissionRepository(
          nextLocationResult: OnboardingPermissionStatus.granted,
        );
        final cubit = OnboardingPermissionCubit(repo);
        await cubit.checkBeforeContinue();

        await cubit.requestLocation();

        expect(
          cubit.state,
          const OnboardingPermissionReady(
            locationStatus: OnboardingPermissionStatus.granted,
            notificationStatus: OnboardingPermissionStatus.notRequested,
            currentPage: OnboardingPermissionReady.notificationSlideIndex,
          ),
        );
        expect(repo.requestLocationCalls, 1);
        expect(repo.requestNotificationCalls, 0);

        await cubit.close();
      },
    );

    test('requestLocation stays on location slide when denied or permanentlyDenied', () async {
      final repo = _FakePermissionRepository(
        nextLocationResult: OnboardingPermissionStatus.denied,
      );
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      await cubit.requestLocation();
      expect(
        cubit.state,
        const OnboardingPermissionReady(
          locationStatus: OnboardingPermissionStatus.denied,
          notificationStatus: OnboardingPermissionStatus.notRequested,
          currentPage: OnboardingPermissionReady.locationSlideIndex,
        ),
      );

      repo.nextLocationResult = OnboardingPermissionStatus.permanentlyDenied;
      await cubit.requestLocation();
      expect(
        cubit.state,
        const OnboardingPermissionReady(
          locationStatus: OnboardingPermissionStatus.permanentlyDenied,
          notificationStatus: OnboardingPermissionStatus.notRequested,
          currentPage: OnboardingPermissionReady.locationSlideIndex,
        ),
      );

      await cubit.close();
    });

    test('proceedAfterLocationPermanentlyDenied marks location resolved and advances to slide 2', () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.permanentlyDenied,
      );
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      cubit.proceedAfterLocationPermanentlyDenied();

      final ready = cubit.state as OnboardingPermissionReady;
      expect(ready.isLocationResolved, isTrue);
      expect(
        ready.currentPage,
        OnboardingPermissionReady.notificationSlideIndex,
      );
      expect(ready.canFinish, isFalse);

      cubit.skipNotification();
      expect((cubit.state as OnboardingPermissionReady).canFinish, isTrue);

      cubit.finish();
      expect(cubit.state, isA<OnboardingPermissionDone>());

      await cubit.close();
    });

    test('requestNotification enables finish after location is resolved without auto-closing', () async {
      final repo = _FakePermissionRepository(
        nextLocationResult: OnboardingPermissionStatus.granted,
        nextNotificationResult: OnboardingPermissionStatus.granted,
      );
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      await cubit.requestLocation();
      await cubit.requestNotification();

      final ready = cubit.state as OnboardingPermissionReady;
      expect(ready.canFinish, isTrue);
      expect(ready.isNotificationGranted, isTrue);

      cubit.finish();
      expect(cubit.state, isA<OnboardingPermissionDone>());

      await cubit.close();
    });

    test('skipNotification marks notification skipped without requesting system dialog', () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.granted,
        notificationStatus: OnboardingPermissionStatus.notRequested,
      );
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      cubit.skipNotification();

      final ready = cubit.state as OnboardingPermissionReady;
      expect(ready.notificationSkipped, isTrue);
      expect(ready.canFinish, isTrue);
      expect(repo.requestNotificationCalls, 0);

      await cubit.close();
    });

    test('manual swipe allows answering notification first but blocks finish until location is resolved', () async {
      final repo = _FakePermissionRepository();
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      cubit.onPageChanged(OnboardingPermissionReady.notificationSlideIndex);
      cubit.skipNotification();

      final ready = cubit.state as OnboardingPermissionReady;
      expect(ready.isNotificationResolved, isTrue);
      expect(ready.isLocationResolved, isFalse);
      expect(ready.canFinish, isFalse);

      cubit.finish();
      expect(cubit.state, isA<OnboardingPermissionReady>());

      cubit.goToLocationSlide();
      expect(
        (cubit.state as OnboardingPermissionReady).currentPage,
        OnboardingPermissionReady.locationSlideIndex,
      );

      await cubit.requestLocation();
      expect((cubit.state as OnboardingPermissionReady).canFinish, isTrue);

      await cubit.close();
    });

    test('openSettings and refreshStatuses update status and auto-advance when location becomes granted', () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.permanentlyDenied,
        notificationStatus: OnboardingPermissionStatus.notRequested,
      );
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      repo.locationStatus = OnboardingPermissionStatus.granted;
      await cubit.openSettings();

      expect(repo.openSettingsCalls, 1);
      final ready = cubit.state as OnboardingPermissionReady;
      expect(ready.isLocationGranted, isTrue);
      expect(
        ready.currentPage,
        OnboardingPermissionReady.notificationSlideIndex,
      );

      repo.notificationStatus = OnboardingPermissionStatus.granted;
      await cubit.refreshStatuses();
      expect(
        (cubit.state as OnboardingPermissionReady).isNotificationGranted,
        isTrue,
      );
      expect((cubit.state as OnboardingPermissionReady).canFinish, isTrue);

      await cubit.close();
    });

    test('concurrent requestLocation and requestNotification calls never trigger duplicate prompts', () async {
      final locCompleter = Completer<OnboardingPermissionStatus>();
      final notifCompleter = Completer<OnboardingPermissionStatus>();
      final repo = _FakePermissionRepository()
        ..locationCompleter = locCompleter
        ..notificationCompleter = notifCompleter;
      final cubit = OnboardingPermissionCubit(repo);
      await cubit.checkBeforeContinue();

      final firstLoc = cubit.requestLocation();
      final secondLoc = cubit.requestLocation();
      expect(repo.requestLocationCalls, 1);
      expect((cubit.state as OnboardingPermissionReady).isProcessing, isTrue);

      await cubit.refreshStatuses();
      expect(repo.checkLocationCalls, 1);

      locCompleter.complete(OnboardingPermissionStatus.granted);
      await Future.wait([firstLoc, secondLoc]);

      final firstNotif = cubit.requestNotification();
      final secondNotif = cubit.requestNotification();
      expect(repo.requestNotificationCalls, 1);

      notifCompleter.complete(OnboardingPermissionStatus.granted);
      await Future.wait([firstNotif, secondNotif]);

      expect((cubit.state as OnboardingPermissionReady).canFinish, isTrue);

      await cubit.close();
    });
  });
}
