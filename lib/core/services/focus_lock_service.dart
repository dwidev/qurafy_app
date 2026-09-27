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

/// Satu aplikasi terpasang seperti yang dilaporkan native Android.
///
/// [iconPngBase64] sudah PNG kecil siap render. Bisa `null` kalau ikonnya
/// gagal dibaca; UI wajib punya tampilan cadangan.
class FocusLockInstalledApp {
  final String packageName;
  final String label;
  final String? iconPngBase64;
  final bool isSystem;

  const FocusLockInstalledApp({
    required this.packageName,
    required this.label,
    this.iconPngBase64,
    this.isSystem = false,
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

/// Bridge tipis ke kunci aplikasi native: Screen Time di iOS, overlay +
/// UsageStats di Android.
///
/// Dua platform memakai channel yang sama (`com.qurafy.app/focus_lock`) tapi
/// tidak semua method berlaku di keduanya. `pickApps` hanya iOS: Android tidak
/// punya picker aplikasi yang bisa dipanggil pihak ketiga, pemilihannya
/// dilakukan di layar Flutter sendiri (`usesInAppPicker`).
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
  bool get _isAndroid => Platform.isAndroid;

  /// Saklar rilis. Saat fitur dimatikan, service ini tidak boleh menyentuh
  /// MethodChannel sama sekali: tidak ada otorisasi yang diminta, tidak ada
  /// picker yang dibuka, tidak ada shield yang dipasang atau dilepas.
  bool get _isDisabled => !FeatureFlags.focusLockEnabled;

  /// Platform yang didukung tapi di bawah versi minimum (iOS < 16, Android < 8)
  /// tetap lolos cek ini — versinya hanya diketahui native, jadi native yang
  /// menjawab `UNSUPPORTED_OS`.
  bool get _isUnavailable => !(_isIos || _isAndroid) || _isDisabled;

  /// Benar kalau pemilihan aplikasi dilakukan di layar Flutter.
  ///
  /// Android tidak menyediakan picker aplikasi untuk pihak ketiga, jadi daftar
  /// aplikasi dibaca lewat `listInstalledApps` dan user memilih di UI Qurafy.
  /// iOS sebaliknya: `FamilyActivityPicker` milik sistem dan Dart tidak pernah
  /// melihat daftar aplikasinya.
  bool get usesInAppPicker => _isAndroid;

  /// Meminta otorisasi mengunci aplikasi, mengembalikan salah satu nilai
  /// `FocusLockAuthStatus`.
  ///
  /// Di Android tidak ada dialog izin: hasilnya dibaca dari izin yang sudah
  /// dipegang user (akses pakai + overlay).
  Future<String> requestAuthorization() async {
    if (_isUnavailable) return FocusLockAuthStatus.unsupported;

    final status = await _channel.invokeMethod<String>('requestAuthorization');
    return status ?? FocusLockAuthStatus.notDetermined;
  }

  /// Membuka `FamilyActivityPicker`. **Hanya iOS.**
  ///
  /// Mengembalikan `null` kalau user membatalkan pemilihan.
  /// Melempar `PlatformException` dengan code `PICKER_UNAVAILABLE` kalau
  /// picker tidak bisa dibuka.
  Future<FocusLockPickedSelection?> pickApps() async {
    if (_isUnavailable) throw _unsupportedException();
    if (!_isIos) {
      throw PlatformException(
        code: 'PICKER_UNAVAILABLE',
        message: 'Pemilihan aplikasi di Android dilakukan di layar Qurafy.',
      );
    }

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

  /// Membaca aplikasi terpasang yang bisa diluncurkan user. **Hanya Android.**
  ///
  /// Daftarnya bisa panjang (100+ entri), tapi hanya dibaca saat layar picker
  /// dibuka, bukan saat sesi baca jalan.
  Future<List<FocusLockInstalledApp>> listInstalledApps() async {
    if (_isDisabled) return const [];
    if (!_isAndroid) throw _unsupportedException();

    final raw = await _channel.invokeMethod<List<Object?>>('listInstalledApps');
    if (raw == null) return const [];

    final apps = <FocusLockInstalledApp>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final packageName = item['packageName'];
      if (packageName is! String || packageName.isEmpty) continue;
      apps.add(
        FocusLockInstalledApp(
          packageName: packageName,
          label: (item['label'] as String?) ?? packageName,
          iconPngBase64: item['iconPngBase64'] as String?,
          isSystem: item['isSystem'] == true,
        ),
      );
    }
    return apps;
  }

  /// Memasang shield untuk selection iOS yang sudah tersimpan.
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

  /// Memasang shield untuk daftar package Android, sekaligus menyalakan
  /// service penjaga yang menggambar overlay.
  ///
  /// Melempar `PlatformException` dengan code `INVALID_SELECTION`,
  /// `AUTH_DENIED`, atau `UNSUPPORTED_OS`.
  Future<bool> applyShieldPackages(List<String> packages) async {
    if (_isUnavailable) throw _unsupportedException();

    final applied = await _channel.invokeMethod<bool>('applyShield', {
      'packages': packages,
    });
    return applied ?? false;
  }

  /// Melepas seluruh shield yang dipasang aplikasi ini, dan mematikan service
  /// penjaga kalau ada.
  ///
  /// Saat fitur dimatikan saklar rilis, tidak ada shield yang mungkin terpasang,
  /// jadi hasilnya `false` tanpa error. Sesi fokus tetap memanggil ini saat
  /// ditutup, dan melempar di situ hanya membuat state gagal palsu.
  Future<bool> clearShield() async {
    if (_isDisabled) return false;
    if (!(_isIos || _isAndroid)) throw _unsupportedException();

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

  /// Membuka layar izin akses pakai Android. **Hanya Android.**
  Future<void> openUsageAccessSettings() async {
    if (!_isAndroid) throw _unsupportedException();

    await _channel.invokeMethod<void>('openUsageAccessSettings');
  }

  /// Membuka layar izin overlay untuk Qurafy. **Hanya Android.**
  Future<void> openOverlaySettings() async {
    if (!_isAndroid) throw _unsupportedException();

    await _channel.invokeMethod<void>('openOverlaySettings');
  }

  /// Dipakai untuk dua sebab yang bagi pemanggil sama saja: platform bukan
  /// iOS/Android, versinya di bawah minimum, atau fiturnya sedang dimatikan
  /// saklar rilis.
  PlatformException _unsupportedException() => PlatformException(
    code: 'UNSUPPORTED_OS',
    message: 'Kunci aplikasi lain belum tersedia di perangkat ini.',
  );
}
