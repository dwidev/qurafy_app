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
  Future<FocusLockConfig?> loadConfig() async {
    final model = await _local.load();
    return model?.toDomain();
  }

  @override
  Future<FocusLockConfig?> pickApps() async {
    final authStatus = await _service.requestAuthorization();

    if (authStatus != FocusLockAuthStatus.approved) {
      await _saveAuthStatus(authStatus);
      throw PlatformException(
        code: authStatus == FocusLockAuthStatus.unsupported
            ? 'UNSUPPORTED_OS'
            : 'AUTH_DENIED',
        message: authStatus == FocusLockAuthStatus.unsupported
            ? 'Fokus kunci aplikasi hanya tersedia di iOS 16 ke atas.'
            : 'Izin Screen Time ditolak, aplikasi lain tidak bisa dikunci.',
      );
    }

    final picked = await _service.pickApps();
    if (picked == null) return null;

    final config = FocusLockConfig(
      selectionBlob: picked.selectionBlob,
      authStatus: FocusLockAuthStatus.approved,
      blockedCount: picked.blockedCount,
      updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );

    await _local.save(FocusLockConfigModel.fromDomain(config));
    return config;
  }

  @override
  Future<void> apply(FocusLockConfig config) async {
    final blob = config.selectionBlob;
    if (blob == null || blob.isEmpty) {
      throw PlatformException(
        code: 'INVALID_SELECTION',
        message: 'Pilihan aplikasi kosong, pilih ulang aplikasi yang dikunci.',
      );
    }

    final applied = await _service.applyShield(blob);
    if (!applied) {
      throw PlatformException(
        code: 'INVALID_SELECTION',
        message: 'Pilihan aplikasi tidak bisa dipasang, pilih ulang.',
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
