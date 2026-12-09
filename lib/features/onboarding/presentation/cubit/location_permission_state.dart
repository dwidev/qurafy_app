import 'package:equatable/equatable.dart';

import '../../domain/entities/onboarding_permission_status.dart';

abstract class LocationPermissionState extends Equatable {
  const LocationPermissionState();

  @override
  List<Object?> get props => [];
}

/// Resolusi timezone perangkat dan pembacaan status izin sedang berlangsung.
class LocationPermissionLoading extends LocationPermissionState {
  const LocationPermissionLoading();
}

/// Siap menampilkan halaman izin lokasi dan notifikasi.
///
/// [timezone] adalah zona waktu perangkat yang akan disinkronkan saat izin
/// lokasi diberikan. [locationStatus] dan [notificationStatus] merefleksikan
/// status izin sistem terkini.
class LocationPermissionReady extends LocationPermissionState {
  final String timezone;
  final OnboardingPermissionStatus locationStatus;
  final OnboardingPermissionStatus notificationStatus;
  final bool isProcessing;

  const LocationPermissionReady({
    required this.timezone,
    this.locationStatus = OnboardingPermissionStatus.notRequested,
    this.notificationStatus = OnboardingPermissionStatus.notRequested,
    this.isProcessing = false,
  });

  bool get isLocationGranted =>
      locationStatus == OnboardingPermissionStatus.granted;

  bool get isLocationPermanentlyDenied =>
      locationStatus == OnboardingPermissionStatus.permanentlyDenied;

  bool get isNotificationGranted =>
      notificationStatus == OnboardingPermissionStatus.granted;

  bool get isNotificationPermanentlyDenied =>
      notificationStatus == OnboardingPermissionStatus.permanentlyDenied;

  /// Notifikasi boleh dilewati selama lokasi tidak ditolak permanen dan
  /// notifikasi belum diizinkan.
  bool get canSkipNotification =>
      !isLocationPermanentlyDenied && !isNotificationGranted;

  LocationPermissionReady copyWith({
    String? timezone,
    OnboardingPermissionStatus? locationStatus,
    OnboardingPermissionStatus? notificationStatus,
    bool? isProcessing,
  }) {
    return LocationPermissionReady(
      timezone: timezone ?? this.timezone,
      locationStatus: locationStatus ?? this.locationStatus,
      notificationStatus: notificationStatus ?? this.notificationStatus,
      isProcessing: isProcessing ?? this.isProcessing,
    );
  }

  @override
  List<Object?> get props => [
    timezone,
    locationStatus,
    notificationStatus,
    isProcessing,
  ];
}

/// Onboarding izin selesai dan siap melanjutkan ke layar berikutnya.
class LocationPermissionDone extends LocationPermissionState {
  const LocationPermissionDone();
}
