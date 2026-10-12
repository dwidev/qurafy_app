import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/services/location_permission_service.dart';
import '../../data/datasources/location_onboarding_local_data_source.dart';
import '../../domain/usecases/resolve_device_timezone_use_case.dart';
import '../../domain/usecases/sync_device_timezone_use_case.dart';
import 'location_permission_state.dart';

/// Mengelola alur onboarding izin lokasi.
///
/// UI hanya memanggil [allow] dan mendengarkan state; tidak ada data source
/// maupun use case yang dipanggil langsung dari lapisan presentasi.
/// Pengguna tidak bisa melewati langkah ini.
@injectable
class LocationPermissionCubit extends Cubit<LocationPermissionState> {
  final ResolveDeviceTimezoneUseCase _resolveTimezone;
  final SyncDeviceTimezoneUseCase _syncTimezone;
  final LocationOnboardingLocalDataSource _localDataSource;

  LocationPermissionCubit(
    this._resolveTimezone,
    this._syncTimezone,
    this._localDataSource,
  ) : super(const LocationPermissionLoading()) {
    load();
  }

  /// Resolve timezone perangkat untuk ditampilkan sebelum pengguna memutuskan.
  Future<void> load() async {
    final timezone = await _resolveTimezone();
    emit(LocationPermissionReady(timezone: timezone));
  }

  /// Minta izin lokasi, lalu (bila diberikan) sinkronkan timezone ke server,
  /// tandai onboarding selesai, dan emit [LocationPermissionDone].
  Future<void> allow() async {
    final current = state;
    if (current is! LocationPermissionReady || current.isProcessing) return;

    emit(
      LocationPermissionReady(timezone: current.timezone, isProcessing: true),
    );

    final granted = await LocationPermissionService.requestAndCheck();
    if (granted) {
      await _syncTimezone();
    }

    await _localDataSource.markDone();
    await _waitUntilResumed();

    emit(const LocationPermissionDone());
  }

  /// Menunggu sampai app kembali ke [AppLifecycleState.resumed].
  ///
  /// Timeout sebagai pengaman bila platform tidak mengirim `resumed`; loop
  /// hanya berjalan selama app belum `resumed`, jadi pada kasus normal tidak
  /// terasa.
  Future<void> _waitUntilResumed() async {
    const timeout = Duration(seconds: 2);
    final sw = Stopwatch()..start();

    while (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.resumed) {
      if (sw.elapsed >= timeout) break;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }
}
