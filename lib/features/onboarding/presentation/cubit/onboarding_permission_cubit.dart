import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/onboarding_permission_status.dart';
import '../../domain/repositories/onboarding_permission_repository.dart';
import 'onboarding_permission_state.dart';

/// Mengelola pemeriksaan dan permintaan izin lokasi serta notifikasi pada
/// overlay carousel setelah tombol Mulai Perjalanan dan sebelum login.
///
/// Overlay hanya ditampilkan bila salah satu izin belum berstatus `granted`.
/// Kunci [OnboardingPermissionReady.isProcessing] dan `_isRefreshing` mencegah
/// dialog sistem atau permintaan ganda.
@injectable
class OnboardingPermissionCubit extends Cubit<OnboardingPermissionState> {
  final OnboardingPermissionRepository _permissionRepository;

  bool _isRefreshing = false;

  OnboardingPermissionCubit(this._permissionRepository)
    : super(const OnboardingPermissionInitial());

  /// Memeriksa status izin terkini sebelum meninggalkan halaman perkenalan.
  ///
  /// Bila kedua izin sudah `granted`, langsung mengemit
  /// [OnboardingPermissionDone] tanpa membuka overlay. Bila belum lengkap,
  /// mengemit [OnboardingPermissionReady] mulai dari slide yang belum selesai.
  Future<void> checkBeforeContinue() async {
    if (isClosed ||
        state is OnboardingPermissionChecking ||
        state is OnboardingPermissionReady ||
        state is OnboardingPermissionDone) {
      return;
    }

    emit(const OnboardingPermissionChecking());

    final locationStatus = await _permissionRepository.checkLocationStatus();
    final notificationStatus = await _permissionRepository
        .checkNotificationStatus();

    if (isClosed) return;

    if (locationStatus == OnboardingPermissionStatus.granted &&
        notificationStatus == OnboardingPermissionStatus.granted) {
      emit(const OnboardingPermissionDone());
      return;
    }

    final initialPage = locationStatus == OnboardingPermissionStatus.granted
        ? OnboardingPermissionReady.notificationSlideIndex
        : OnboardingPermissionReady.locationSlideIndex;

    emit(
      OnboardingPermissionReady(
        locationStatus: locationStatus,
        notificationStatus: notificationStatus,
        currentPage: initialPage,
      ),
    );
  }

  /// Menyelaraskan indeks halaman saat pengguna melakukan swipe manual antar
  /// slide carousel.
  void onPageChanged(int page) {
    final current = state;
    if (current is! OnboardingPermissionReady) return;
    final clamped = page.clamp(
      OnboardingPermissionReady.locationSlideIndex,
      OnboardingPermissionReady.notificationSlideIndex,
    );
    if (current.currentPage == clamped) return;
    emit(current.copyWith(currentPage: clamped));
  }

  /// Meminta izin lokasi dari slide pertama dan berpindah otomatis ke slide
  /// notifikasi ketika izin diberikan.
  Future<void> requestLocation() async {
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;
    if (current.isLocationGranted) return;

    if (current.isLocationPermanentlyDenied) {
      await openSettings();
      return;
    }

    emit(current.copyWith(isProcessing: true));
    final locationStatus = await _permissionRepository.requestLocation();

    if (isClosed) return;
    final latest = state;
    if (latest is! OnboardingPermissionReady) return;

    final granted = locationStatus == OnboardingPermissionStatus.granted;
    emit(
      latest.copyWith(
        locationStatus: locationStatus,
        locationProceededAfterPermanentDenial: false,
        currentPage: granted
            ? OnboardingPermissionReady.notificationSlideIndex
            : latest.currentPage,
        isProcessing: false,
      ),
    );
  }

  /// Menandai pengguna memilih lanjut dari slide lokasi yang ditolak permanen
  /// lalu berpindah otomatis ke slide notifikasi.
  void proceedAfterLocationPermanentlyDenied() {
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;
    if (!current.isLocationPermanentlyDenied) return;

    emit(
      current.copyWith(
        locationProceededAfterPermanentDenial: true,
        currentPage: OnboardingPermissionReady.notificationSlideIndex,
      ),
    );
  }

  /// Meminta izin notifikasi dari slide kedua dan mencatatnya sebagai terjawab.
  Future<void> requestNotification() async {
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;
    if (current.isNotificationGranted) return;

    if (current.isNotificationPermanentlyDenied) {
      await openSettings();
      return;
    }

    emit(current.copyWith(isProcessing: true));
    final notificationStatus = await _permissionRepository
        .requestNotification();

    if (isClosed) return;
    final latest = state;
    if (latest is! OnboardingPermissionReady) return;

    emit(
      latest.copyWith(
        notificationStatus: notificationStatus,
        notificationAnswered: true,
        notificationSkipped: false,
        isProcessing: false,
      ),
    );
  }

  /// Melewati izin notifikasi tanpa memunculkan dialog sistem.
  void skipNotification() {
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;
    if (current.isNotificationGranted) return;

    emit(current.copyWith(notificationSkipped: true));
  }

  /// Mengarahkan carousel kembali ke slide lokasi bila pengguna menyelesaikan
  /// notifikasi terlebih dahulu.
  void goToLocationSlide() {
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;

    emit(
      current.copyWith(
        currentPage: OnboardingPermissionReady.locationSlideIndex,
      ),
    );
  }

  /// Membuka pengaturan sistem lalu menyegarkan status izin saat kembali.
  Future<void> openSettings() async {
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;

    emit(current.copyWith(isProcessing: true));
    try {
      await _permissionRepository.openSystemSettings();
    } finally {
      if (!isClosed && state is OnboardingPermissionReady) {
        emit(
          (state as OnboardingPermissionReady).copyWith(isProcessing: false),
        );
      }
    }

    await refreshStatuses();
  }

  /// Menyegarkan status izin saat aplikasi kembali aktif atau pulang dari
  /// pengaturan sistem. Otomatis maju ke slide notifikasi bila lokasi baru
  /// saja diizinkan saat pengguna berada di slide lokasi.
  Future<void> refreshStatuses() async {
    if (isClosed || _isRefreshing) return;
    final current = state;
    if (current is! OnboardingPermissionReady || current.isProcessing) return;

    _isRefreshing = true;
    try {
      final locationStatus = await _permissionRepository.checkLocationStatus();
      final notificationStatus = await _permissionRepository
          .checkNotificationStatus();

      if (isClosed) return;
      final latest = state;
      if (latest is! OnboardingPermissionReady || latest.isProcessing) return;

      final locationNewlyGranted =
          !latest.isLocationGranted &&
          locationStatus == OnboardingPermissionStatus.granted;
      final nextPage =
          locationNewlyGranted &&
              latest.currentPage == OnboardingPermissionReady.locationSlideIndex
          ? OnboardingPermissionReady.notificationSlideIndex
          : latest.currentPage;

      emit(
        latest.copyWith(
          locationStatus: locationStatus,
          notificationStatus: notificationStatus,
          currentPage: nextPage,
          locationProceededAfterPermanentDenial:
              locationStatus == OnboardingPermissionStatus.permanentlyDenied
              ? latest.locationProceededAfterPermanentDenial
              : false,
          notificationSkipped:
              notificationStatus == OnboardingPermissionStatus.granted
              ? false
              : latest.notificationSkipped,
        ),
      );
    } finally {
      _isRefreshing = false;
    }
  }

  /// Menyelesaikan alur overlay dan memberi sinyal untuk menutup overlay lalu
  /// lanjut ke halaman login.
  void finish() {
    final current = state;
    if (current is! OnboardingPermissionReady ||
        current.isProcessing ||
        !current.canFinish) {
      return;
    }

    emit(const OnboardingPermissionDone());
  }
}
