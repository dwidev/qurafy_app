import 'dart:io';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../constants/feature_flags.dart';
import '../constants/focus_lock_status.dart';

/// Hasil `pickApps` dari sisi iOS.
///
/// [selectionBlob] opaque: Dart tidak pernah mem-parse isinya. [blockedCount]
/// dilaporkan native karena hanya native yang tahu berapa token aplikasi yang
/// benar-benar masuk ke dalam selection.
class FocusLockPickedSelection {
  final String selectionBlob;
  final int blockedCount;

  const FocusLockPickedSelection({
    required this.selectionBlob,
    required this.blockedCount,
  });
}

/// Snapshot state shield yang dibaca langsung dari platform.
class FocusLockPlatformStatus {
  final bool isShieldActive;
  final bool isSelectionValid;
  final String authStatus;

  const FocusLockPlatformStatus({
    required this.isShieldActive,
    required this.isSelectionValid,
    required this.authStatus,
  });
}

/// Bridge tipis ke Screen Time API (FamilyControls + ManagedSettings).
///
/// Setiap kegagalan diteruskan ke Dart sebagai `PlatformException`. Berbeda
/// dengan `LiveActivityService`, service ini **tidak** menelan error: shield
/// yang gagal dipasang adalah kegagalan fitur yang harus terlihat, bukan
/// dekorasi best-effort.
@lazySingleton
class FocusLockService {
  static const MethodChannel _channel = MethodChannel(
    'com.qurafy.app/focus_lock',
  );

  bool get _isIos => Platform.isIOS;

  /// Saklar rilis. Saat fitur dimatikan, service ini tidak boleh menyentuh
  /// MethodChannel sama sekali: tidak ada otorisasi yang diminta, tidak ada
  /// picker yang dibuka, tidak ada shield yang dipasang atau dilepas.
  bool get _isDisabled => !FeatureFlags.focusLockEnabled;

  bool get _isUnavailable => !_isIos || _isDisabled;

  /// Meminta otorisasi Screen Time, mengembalikan salah satu nilai
  /// `FocusLockAuthStatus`.
  Future<String> requestAuthorization() async {
    if (_isUnavailable) return FocusLockAuthStatus.unsupported;

    final status = await _channel.invokeMethod<String>('requestAuthorization');
    return status ?? FocusLockAuthStatus.notDetermined;
  }

  /// Membuka `FamilyActivityPicker`.
  ///
  /// Mengembalikan `null` kalau user membatalkan pemilihan.
  /// Melempar `PlatformException` dengan code `PICKER_UNAVAILABLE` kalau
  /// picker tidak bisa dibuka.
  Future<FocusLockPickedSelection?> pickApps() async {
    if (_isUnavailable) throw _unsupportedException();

    final raw = await _channel.invokeMethod<Map<Object?, Object?>>('pickApps');
    if (raw == null) return null;

    final blob = raw['selectionBlob'] as String?;
    if (blob == null || blob.isEmpty) return null;

    final count = raw['blockedCount'];
    return FocusLockPickedSelection(
      selectionBlob: blob,
      blockedCount: count is int ? count : 0,
    );
  }

  /// Memasang shield untuk selection yang sudah tersimpan.
  ///
  /// Melempar `PlatformException` dengan code `INVALID_SELECTION`,
  /// `AUTH_DENIED`, atau `UNSUPPORTED_OS`.
  Future<bool> applyShield(String selectionBlob) async {
    if (_isUnavailable) throw _unsupportedException();

    final applied = await _channel.invokeMethod<bool>('applyShield', {
      'selectionBlob': selectionBlob,
    });
    return applied ?? false;
  }

  /// Melepas seluruh shield yang dipasang aplikasi ini.
  ///
  /// Saat fitur dimatikan saklar rilis, tidak ada shield yang mungkin terpasang,
  /// jadi hasilnya `false` tanpa error. Sesi fokus tetap memanggil ini saat
  /// ditutup, dan melempar di situ hanya membuat state gagal palsu.
  Future<bool> clearShield() async {
    if (_isDisabled) return false;
    if (!_isIos) throw _unsupportedException();

    final cleared = await _channel.invokeMethod<bool>('clearShield');
    return cleared ?? false;
  }

  /// Membaca state shield saat ini tanpa mengubah apa pun.
  Future<FocusLockPlatformStatus> getStatus() async {
    if (_isUnavailable) {
      return const FocusLockPlatformStatus(
        isShieldActive: false,
        isSelectionValid: false,
        authStatus: FocusLockAuthStatus.unsupported,
      );
    }

    final raw = await _channel.invokeMethod<Map<Object?, Object?>>('getStatus');
    return FocusLockPlatformStatus(
      isShieldActive: raw?['isShieldActive'] == true,
      isSelectionValid: raw?['isSelectionValid'] == true,
      authStatus:
          (raw?['authStatus'] as String?) ?? FocusLockAuthStatus.notDetermined,
    );
  }

  /// Dipakai untuk dua sebab yang bagi pemanggil sama saja: platform bukan
  /// iOS 16 ke atas, atau fiturnya sedang dimatikan saklar rilis.
  PlatformException _unsupportedException() => PlatformException(
    code: 'UNSUPPORTED_OS',
    message: 'Kunci aplikasi lain belum tersedia di build ini.',
  );
}
