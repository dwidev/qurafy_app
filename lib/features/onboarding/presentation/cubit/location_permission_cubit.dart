import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../data/datasources/location_onboarding_local_data_source.dart';
import '../../domain/entities/onboarding_permission_status.dart';
import '../../domain/repositories/onboarding_permission_repository.dart';
import '../../domain/usecases/resolve_device_timezone_use_case.dart';
import '../../domain/usecases/sync_device_timezone_use_case.dart';
import 'location_permission_state.dart';

/// Mengelola alur gabungan onboarding izin lokasi dan notifikasi.
///
/// Lokasi bersifat wajib (dengan jalur Buka Pengaturan bila ditolak permanen),
/// sedangkan notifikasi bersifat opsional dan dapat dilewati. Permintaan lewat
/// CTA utama berjalan berurutan: lokasi terlebih dahulu, lalu notifikasi,
/// dengan kunci [LocationPermissionReady.isProcessing] agar tidak pernah ada
/// permintaan ganda.
@injectable
class LocationPermissionCubit extends Cubit<LocationPermissionState> {
  final ResolveDeviceTimezoneUseCase _resolveTimezone;
  final SyncDeviceTimezoneUseCase _syncTimezone;
  final LocationOnboardingLocalDataSource _localDataSource;
  final OnboardingPermissionRepository _permissionRepository;

  bool _timezoneSynced = false;
  bool _isRefreshing = false;

  LocationPermissionCubit(
    this._resolveTimezone,
    this._syncTimezone,
    this._localDataSource,
    this._permissionRepository,
  ) : super(const LocationPermissionLoading()) {
    load();
  }

  /// Memuat timezone perangkat serta status izin lokasi dan notifikasi terkini.
  Future<void> load() async {
    final timezone = await _resolveTimezone();
    final locationStatus = await _permissionRepository.checkLocationStatus();
    final notificationStatus = await _permissionRepository
        .checkNotificationStatus();

    if (locationStatus == OnboardingPermissionStatus.granted) {
      await _syncTimezoneOnce();
    }

    if (isClosed) return;
    emit(
      LocationPermissionReady(
        timezone: timezone,
        locationStatus: locationStatus,
        notificationStatus: notificationStatus,
      ),
    );
  }

  /// Menyegarkan status izin saat aplikasi kembali aktif atau pulang dari
  /// pengaturan sistem. Diabaikan bila ada permintaan yang sedang berlangsung.
  Future<void> refreshStatuses() async {
    if (isClosed || _isRefreshing) return;
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;

    _isRefreshing = true;
    try {
      final locationStatus = await _permissionRepository.checkLocationStatus();
      final notificationStatus = await _permissionRepository
          .checkNotificationStatus();

      if (locationStatus == OnboardingPermissionStatus.granted) {
        await _syncTimezoneOnce();
      }

      if (isClosed) return;
      final latest = state;
      if (latest is! LocationPermissionReady || latest.isProcessing) return;

      emit(
        latest.copyWith(
          locationStatus: locationStatus,
          notificationStatus: notificationStatus,
        ),
      );
    } finally {
      _isRefreshing = false;
    }
  }

  /// Menjalankan aksi CTA utama secara berurutan: lokasi dulu, lalu notifikasi.
  ///
  /// Bila lokasi ditolak permanen, aksi diarahkan ke pengaturan sistem. Bila
  /// lokasi sudah diberikan dan notifikasi tidak lagi berstatus belum diminta,
  /// alur langsung menyelesaikan onboarding.
  Future<void> allow() async {
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;

    if (current.isLocationPermanentlyDenied) {
      await openSettings();
      return;
    }

    if (current.isLocationGranted &&
        current.notificationStatus != OnboardingPermissionStatus.notRequested) {
      emit(current.copyWith(isProcessing: true));
      await _syncTimezoneOnce();
      await _finishOnboarding();
      return;
    }

    emit(current.copyWith(isProcessing: true));

    var locationStatus = current.locationStatus;
    var notificationStatus = current.notificationStatus;

    if (locationStatus != OnboardingPermissionStatus.granted) {
      locationStatus = await _permissionRepository.requestLocation();
      if (locationStatus != OnboardingPermissionStatus.granted) {
        if (isClosed) return;
        emit(
          current.copyWith(locationStatus: locationStatus, isProcessing: false),
        );
        return;
      }

      await _syncTimezoneOnce();
      if (isClosed) return;
      emit(
        current.copyWith(locationStatus: locationStatus, isProcessing: true),
      );
      await _waitUntilResumed();
    }

    if (notificationStatus == OnboardingPermissionStatus.notRequested) {
      notificationStatus = await _permissionRepository.requestNotification();
    }

    if (notificationStatus == OnboardingPermissionStatus.granted) {
      await _finishOnboarding();
      return;
    }

    if (isClosed) return;
    emit(
      current.copyWith(
        locationStatus: locationStatus,
        notificationStatus: notificationStatus,
        isProcessing: false,
      ),
    );
  }

  /// Melewati izin notifikasi dan melanjutkan onboarding bila lokasi sudah
  /// atau berhasil diberikan. Tidak pernah memicu dialog izin notifikasi.
  Future<void> skipNotification() async {
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;
    if (current.isLocationPermanentlyDenied) return;

    emit(current.copyWith(isProcessing: true));

    var locationStatus = current.locationStatus;
    if (locationStatus != OnboardingPermissionStatus.granted) {
      locationStatus = await _permissionRepository.requestLocation();
      if (locationStatus != OnboardingPermissionStatus.granted) {
        if (isClosed) return;
        emit(
          current.copyWith(locationStatus: locationStatus, isProcessing: false),
        );
        return;
      }
    }

    await _syncTimezoneOnce();
    await _finishOnboarding();
  }

  /// Menangani ketukan pada baris lokasi: meminta izin bila belum diberikan
  /// atau membuka pengaturan bila ditolak permanen.
  Future<void> onLocationTileTap() async {
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;
    if (current.isLocationGranted) return;

    if (current.isLocationPermanentlyDenied) {
      await openSettings();
      return;
    }

    emit(current.copyWith(isProcessing: true));
    final locationStatus = await _permissionRepository.requestLocation();
    if (locationStatus == OnboardingPermissionStatus.granted) {
      await _syncTimezoneOnce();
    }

    if (isClosed) return;
    emit(current.copyWith(locationStatus: locationStatus, isProcessing: false));
  }

  /// Menangani ketukan pada baris notifikasi: meminta izin bila belum
  /// diberikan atau membuka pengaturan bila ditolak permanen.
  Future<void> onNotificationTileTap() async {
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;
    if (current.isNotificationGranted) return;

    if (current.isNotificationPermanentlyDenied) {
      await openSettings();
      return;
    }

    emit(current.copyWith(isProcessing: true));
    final notificationStatus = await _permissionRepository
        .requestNotification();

    if (isClosed) return;
    emit(
      current.copyWith(
        notificationStatus: notificationStatus,
        isProcessing: false,
      ),
    );
  }

  /// Membuka pengaturan aplikasi sistem lalu menyegarkan status izin.
  Future<void> openSettings() async {
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;

    await _permissionRepository.openSystemSettings();
    await refreshStatuses();
  }

  /// Menyinkronkan zona waktu perangkat ke server maksimal sekali per sesi.
  Future<void> _syncTimezoneOnce() async {
    if (_timezoneSynced) return;
    await _syncTimezone();
    _timezoneSynced = true;
  }

  /// Menandai onboarding izin selesai dan mengemit [LocationPermissionDone].
  Future<void> _finishOnboarding() async {
    await _localDataSource.markDone();
    await _waitUntilResumed();
    if (isClosed) return;
    emit(const LocationPermissionDone());
  }

  /// Menunggu sampai aplikasi kembali ke [AppLifecycleState.resumed] setelah
  /// dialog sistem ditutup.
  Future<void> _waitUntilResumed() async {
    final initial = WidgetsBinding.instance.lifecycleState;
    if (initial == null || initial == AppLifecycleState.resumed) return;

    const timeout = Duration(seconds: 2);
    final sw = Stopwatch()..start();

    while (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.resumed) {
      if (sw.elapsed >= timeout) break;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }
}
