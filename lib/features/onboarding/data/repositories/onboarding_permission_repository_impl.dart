import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/services/location_permission_service.dart';
import '../../../../core/services/notification_permission_service.dart';
import '../../../../core/storage/qurafy_preference_store.dart';
import '../../domain/entities/onboarding_permission_status.dart';
import '../../domain/repositories/onboarding_permission_repository.dart';

/// Implementasi [OnboardingPermissionRepository] untuk Android 13+ dan iOS.
///
/// Memetakan status `geolocator` dan `permission_handler` menjadi empat status
/// terpadu (`notRequested`, `granted`, `denied`, `permanentlyDenied`) dengan
/// memanfaatkan penanda `askedKey` di [QurafyPreferenceStore].
@LazySingleton(as: OnboardingPermissionRepository)
class OnboardingPermissionRepositoryImpl
    implements OnboardingPermissionRepository {
  final QurafyPreferenceStore _store;

  const OnboardingPermissionRepositoryImpl(this._store);

  @override
  Future<OnboardingPermissionStatus> checkLocationStatus() async {
    final permission = await LocationPermissionService.checkStatus();
    return mapLocationPermission(
      permission,
      hasBeenAsked: LocationPermissionService.hasBeenAsked(_store),
    );
  }

  @override
  Future<OnboardingPermissionStatus> requestLocation() async {
    final permission = await LocationPermissionService.requestStatus(
      store: _store,
    );
    return mapLocationPermission(permission, hasBeenAsked: true);
  }

  @override
  Future<OnboardingPermissionStatus> checkNotificationStatus() async {
    final status = await NotificationPermissionService.checkStatus();
    return mapNotificationPermission(
      status,
      hasBeenAsked: NotificationPermissionService.hasBeenAsked(_store),
    );
  }

  @override
  Future<OnboardingPermissionStatus> requestNotification() async {
    final status = await NotificationPermissionService.requestStatus(
      store: _store,
    );
    return mapNotificationPermission(status, hasBeenAsked: true);
  }

  @override
  Future<bool> openSystemSettings() {
    return NotificationPermissionService.openSystemSettings();
  }

  /// Memetakan status lokasi dari `geolocator` ke [OnboardingPermissionStatus].
  static OnboardingPermissionStatus mapLocationPermission(
    LocationPermission permission, {
    required bool hasBeenAsked,
  }) {
    switch (permission) {
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return OnboardingPermissionStatus.granted;
      case LocationPermission.deniedForever:
        return OnboardingPermissionStatus.permanentlyDenied;
      case LocationPermission.denied:
        return hasBeenAsked
            ? OnboardingPermissionStatus.denied
            : OnboardingPermissionStatus.notRequested;
      case LocationPermission.unableToDetermine:
        return OnboardingPermissionStatus.notRequested;
    }
  }

  /// Memetakan status notifikasi dari `permission_handler` ke
  /// [OnboardingPermissionStatus] untuk Android 13+ dan iOS.
  static OnboardingPermissionStatus mapNotificationPermission(
    PermissionStatus status, {
    required bool hasBeenAsked,
  }) {
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return OnboardingPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return OnboardingPermissionStatus.permanentlyDenied;
    }
    return hasBeenAsked
        ? OnboardingPermissionStatus.denied
        : OnboardingPermissionStatus.notRequested;
  }
}
