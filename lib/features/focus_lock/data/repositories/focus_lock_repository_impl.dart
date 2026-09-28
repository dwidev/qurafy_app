import 'package:flutter/services.dart' show PlatformException;
import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/services/focus_lock_service.dart';
import '../../domain/entities/focus_lock_config.dart';
import '../../domain/repositories/focus_lock_repository.dart';
import '../datasources/focus_lock_local_data_source.dart';
import '../models/focus_lock_config_model.dart';

/// Menggabungkan penyimpanan lokal dengan bridge native.
///
/// Service sengaja tetap tipis: izin, penyimpanan, dan keputusan soal selection
/// kosong semuanya di sini, bukan di layer service.
@LazySingleton(as: FocusLockRepository)
class FocusLockRepositoryImpl implements FocusLockRepository {
  final FocusLockLocalDataSource _local;
  final FocusLockService _service;

  const FocusLockRepositoryImpl(this._local, this._service);

  @override
  bool get requiresSelection => _service.requiresSelection;

  @override
  Future<FocusLockConfig?> loadConfig() async {
    final model = await _local.load();
    return model?.toDomain();
  }

  @override
  Future<FocusLockConfig?> pickApps() async {
    if (!_service.requiresSelection) {
      throw PlatformException(
        code: 'PICKER_UNAVAILABLE',
        message: 'Pemilihan aplikasi hanya tersedia di iOS.',
      );
    }

    final picked = await _service.pickApps();
    // User menutup picker tanpa memilih: pilihan lama tetap dipakai, jadi tidak
    // ada yang ditulis ke storage.
    if (picked == null) return null;

    final model = FocusLockConfigModel(
      selectionBlob: picked.selectionBlob,
      // Picker sistem hanya terbuka setelah otorisasi Screen Time diberikan.
      authStatus: FocusLockAuthStatus.approved,
      blockedCount: picked.blockedCount,
      updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
    await _local.save(model);

    return model.toDomain();
  }

  @override
  Future<String> requestAuthorization() => _service.requestAuthorization();

  @override
  Future<void> openPermissionSettings(FocusLockPermissionSettings settings) {
    // Kebalikan dari `requiresSelection`: pintasan Pengaturan ini hanya ada di
    // Android. iOS meminta izinnya sendiri lewat picker sistem.
    if (_service.requiresSelection) {
      throw PlatformException(
        code: 'UNSUPPORTED_OS',
        message: 'Pengaturan izin Android tidak berlaku di perangkat ini.',
      );
    }

    return switch (settings) {
      FocusLockPermissionSettings.overlay => _service.openOverlaySettings(),
      FocusLockPermissionSettings.dnd => _service.openDndSettings(),
    };
  }

  @override
  Future<bool> apply() async {
    if (!_service.requiresSelection) {
      final applied = await _service.applyShieldPackages();
      if (!applied) throw _applyFailed();
      return true;
    }

    final config = await loadConfig();
    if (config == null || !config.hasSelection) return false;

    final applied = await _service.applyShield(_requireBlob(config));
    if (!applied) throw _applyFailed();
    return true;
  }

  @override
  Future<void> release() async {
    await _service.clearShield();
  }

  @override
  Future<FocusLockStatus> status() async {
    final platform = await _service.getStatus();
    return FocusLockStatus(
      isShieldActive: platform.isShieldActive,
      isSelectionValid: platform.isSelectionValid,
      authStatus: platform.authStatus,
      isDndGranted: platform.isDndGranted,
      isDndActive: platform.isDndActive,
    );
  }

  /// Selection iOS yang kosong tidak bisa dipasang, dan itu kesalahan yang harus
  /// terlihat user, bukan diam-diam dilewati.
  String _requireBlob(FocusLockConfig config) {
    final blob = config.selectionBlob;
    if (blob == null || blob.isEmpty) {
      throw PlatformException(
        code: 'INVALID_SELECTION',
        message: 'Pilihan aplikasi kosong, pilih ulang aplikasi yang dikunci.',
      );
    }
    return blob;
  }

  /// Native menolak memasang shield.
  ///
  /// Kegagalan ini selalu dilempar, tidak pernah dikembalikan sebagai `false`:
  /// `false` sudah dipakai untuk "user belum memilih apa pun", sedangkan sesi
  /// baca yang berjalan tanpa shield adalah kegagalan fitur.
  PlatformException _applyFailed() => PlatformException(
    code: 'INVALID_SELECTION',
    message: 'Kunci aplikasi tidak bisa dipasang. Coba lagi sebentar lagi.',
  );
}
