import 'package:equatable/equatable.dart';

import '../../domain/entities/onboarding_permission_status.dart';

/// State untuk alur overlay carousel izin lokasi dan notifikasi setelah
/// perkenalan onboarding dan sebelum masuk ke halaman login.
abstract class OnboardingPermissionState extends Equatable {
  const OnboardingPermissionState();

  @override
  List<Object?> get props => [];
}

/// Pemeriksaan izin belum dimulai (pengguna masih melihat slide intro).
class OnboardingPermissionInitial extends OnboardingPermissionState {
  const OnboardingPermissionInitial();
}

/// Status izin lokasi dan notifikasi sedang diperiksa sebelum memutuskan
/// apakah overlay perlu tampil atau langsung lanjut ke login.
class OnboardingPermissionChecking extends OnboardingPermissionState {
  const OnboardingPermissionChecking();
}

/// Izin belum lengkap sehingga overlay carousel dua slide perlu ditampilkan.
///
/// Slide pertama adalah Lokasi (wajib, dengan jalur Buka Pengaturan + Lanjut
/// saat ditolak permanen) dan slide kedua adalah Notifikasi (opsional dan
/// boleh dilewati). Tombol Lanjut untuk menutup overlay dan menuju login
/// aktif hanya ketika [canFinish] bernilai `true`.
class OnboardingPermissionReady extends OnboardingPermissionState {
  static const int locationSlideIndex = 0;
  static const int notificationSlideIndex = 1;
  static const int slideCount = 2;

  final OnboardingPermissionStatus locationStatus;
  final OnboardingPermissionStatus notificationStatus;
  final int currentPage;
  final bool locationProceededAfterPermanentDenial;
  final bool notificationAnswered;
  final bool notificationSkipped;
  final bool isProcessing;

  const OnboardingPermissionReady({
    this.locationStatus = OnboardingPermissionStatus.notRequested,
    this.notificationStatus = OnboardingPermissionStatus.notRequested,
    this.currentPage = locationSlideIndex,
    this.locationProceededAfterPermanentDenial = false,
    this.notificationAnswered = false,
    this.notificationSkipped = false,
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

  /// Lokasi dianggap selesai saat izin diberikan, atau saat pengguna memilih
  /// opsi Lanjut setelah izin ditolak permanen.
  bool get isLocationResolved =>
      isLocationGranted ||
      (isLocationPermanentlyDenied && locationProceededAfterPermanentDenial);

  /// Notifikasi dianggap selesai saat izin diberikan, sudah dijawab pada sesi
  /// ini, atau dilewati oleh pengguna.
  bool get isNotificationResolved =>
      isNotificationGranted || notificationAnswered || notificationSkipped;

  /// Overlay siap ditutup menuju login bila kedua izin selesai atau notifikasi
  /// telah dilewati.
  bool get canFinish => isLocationResolved && isNotificationResolved;

  OnboardingPermissionReady copyWith({
    OnboardingPermissionStatus? locationStatus,
    OnboardingPermissionStatus? notificationStatus,
    int? currentPage,
    bool? locationProceededAfterPermanentDenial,
    bool? notificationAnswered,
    bool? notificationSkipped,
    bool? isProcessing,
  }) {
    return OnboardingPermissionReady(
      locationStatus: locationStatus ?? this.locationStatus,
      notificationStatus: notificationStatus ?? this.notificationStatus,
      currentPage: currentPage ?? this.currentPage,
      locationProceededAfterPermanentDenial:
          locationProceededAfterPermanentDenial ??
          this.locationProceededAfterPermanentDenial,
      notificationAnswered: notificationAnswered ?? this.notificationAnswered,
      notificationSkipped: notificationSkipped ?? this.notificationSkipped,
      isProcessing: isProcessing ?? this.isProcessing,
    );
  }

  @override
  List<Object?> get props => [
    locationStatus,
    notificationStatus,
    currentPage,
    locationProceededAfterPermanentDenial,
    notificationAnswered,
    notificationSkipped,
    isProcessing,
  ];
}

/// Semua izin sudah lengkap atau pengguna menyelesaikan overlay; lanjut ke
/// layar login.
class OnboardingPermissionDone extends OnboardingPermissionState {
  const OnboardingPermissionDone();
}
