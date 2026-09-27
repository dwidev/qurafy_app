import 'package:flutter/services.dart' show PlatformException;
import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/services/focus_lock_service.dart';
import '../../domain/entities/focus_lock_app.dart';
import '../../domain/entities/focus_lock_config.dart';
import '../../domain/entities/focus_lock_pick_outcome.dart';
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
  bool get usesInAppPicker => _service.usesInAppPicker;

  @override
  Future<FocusLockConfig?> loadConfig() async {
    final model = await _local.load();
    return model?.toDomain();
  }

  @override
  Future<String> requestAuthorization() => _service.requestAuthorization();

  @override
  Future<FocusLockPickOutcome> pickApps() async {
    final authStatus = await _service.requestAuthorization();

    if (authStatus == FocusLockAuthStatus.approved) {
      // Android tidak punya picker sistem: yang bisa dilakukan native hanya
      // memberi tahu bahwa izinnya sudah lengkap. Sisanya di layar Flutter.
      if (_service.usesInAppPicker) {
        return const FocusLockPickOutcome.inAppPicker();
      }

      final picked = await _service.pickApps();
      if (picked == null) return const FocusLockPickOutcome();

      final config = FocusLockConfig(
        selectionBlob: picked.selectionBlob,
        authStatus: FocusLockAuthStatus.approved,
        blockedCount: picked.blockedCount,
        updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );

      await _local.save(FocusLockConfigModel.fromDomain(config));
      return FocusLockPickOutcome(config: config);
    }

    await _saveAuthStatus(authStatus);

    // Android masih bisa lanjut: layar pemilihan menampilkan izin mana yang
    // kurang beserta pintasan ke Pengaturan. Melempar di sini hanya membuat
    // user mentok tanpa jalan keluar.
    if (_service.usesInAppPicker) {
      return const FocusLockPickOutcome.inAppPicker();
    }

    throw PlatformException(
      code: authStatus == FocusLockAuthStatus.unsupported
          ? 'UNSUPPORTED_OS'
          : 'AUTH_DENIED',
      message: authStatus == FocusLockAuthStatus.unsupported
          ? 'Kunci aplikasi lain tidak didukung di perangkat ini.'
          : 'Izin mengunci aplikasi ditolak, aplikasi lain tidak bisa dikunci.',
    );
  }

  @override
  Future<List<FocusLockApp>> listInstalledApps() async {
    if (!_service.usesInAppPicker) {
      throw PlatformException(
        code: 'UNSUPPORTED_OS',
        message: 'Daftar aplikasi hanya bisa dibaca di Android.',
      );
    }

    final apps = await _service.listInstalledApps();
    return apps
        .map(
          (app) => FocusLockApp(
            packageName: app.packageName,
            label: app.label,
            iconPngBase64: app.iconPngBase64,
            isSystem: app.isSystem,
          ),
        )
        .toList();
  }

  @override
  Future<FocusLockConfig> savePickedApps(List<String> packages) async {
    if (packages.isEmpty) {
      throw PlatformException(
        code: 'INVALID_SELECTION',
        message: 'Pilih minimal satu aplikasi untuk dikunci.',
      );
    }

    if (!_service.usesInAppPicker) {
      throw PlatformException(
        code: 'UNSUPPORTED_OS',
        message: 'Pilihan aplikasi di iOS dibuat lewat picker sistem.',
      );
    }

    // Status izin dibaca ulang dari platform, bukan disalin dari config lama:
    // user bisa mencabut izin kapan saja selama layar pemilihan terbuka.
    final authStatus = await _service.requestAuthorization();
    final config = FocusLockConfig(
      blockedPackages: packages,
      authStatus: authStatus,
      blockedCount: packages.length,
      updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );

    await _local.save(FocusLockConfigModel.fromDomain(config));
    return config;
  }

  @override
  Future<void> openPermissionSettings(FocusLockPermissionSettings settings) {
    if (!_service.usesInAppPicker) {
      throw PlatformException(
        code: 'UNSUPPORTED_OS',
        message: 'Pengaturan izin Android tidak berlaku di perangkat ini.',
      );
    }

    return switch (settings) {
      FocusLockPermissionSettings.usageAccess =>
        _service.openUsageAccessSettings(),
      FocusLockPermissionSettings.overlay => _service.openOverlaySettings(),
    };
  }

  @override
  Future<void> apply(FocusLockConfig config) async {
    final applied = config.isAndroidShape
        ? await _service.applyShieldPackages(config.blockedPackages)
        : await _service.applyShield(_requireBlob(config));

    if (!applied) {
      throw PlatformException(
        code: 'INVALID_SELECTION',
        message: 'Kunci aplikasi tidak bisa dipasang, pilih ulang aplikasinya.',
      );
    }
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

  /// Menyimpan status izin terbaru tanpa menghapus pilihan aplikasi lama, biar
  /// UI bisa menjelaskan kenapa picker tidak terbuka.
  Future<void> _saveAuthStatus(String authStatus) async {
    final existing = await _local.load();
    if (existing == null) return;

    await _local.save(
      FocusLockConfigModel.fromDomain(
        existing.toDomain().copyWith(authStatus: authStatus),
      ),
    );
  }
}
