import 'dart:io';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../constants/app_identity.dart';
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
///
/// [isDndGranted] dan [isDndActive] hanya diisi Android: iOS tidak punya
/// padanan Jangan Ganggu di dalam fitur ini, jadi keduanya tetap `false` di
/// sana dan baris DND tidak ditampilkan.
class FocusLockPlatformStatus {
  final bool isShieldActive;
  final bool isSelectionValid;
  final String authStatus;

  /// Izin Jangan Ganggu dipegang user. Tanpa ini rule-nya tidak bisa menyala,
  /// tapi sesi baca tetap berjalan (D-AD-7).
  final bool isDndGranted;

  /// Rule Jangan Ganggu Qurafy sedang menyala.
  final bool isDndActive;

  const FocusLockPlatformStatus({
    required this.isShieldActive,
    required this.isSelectionValid,
    required this.authStatus,
    this.isDndGranted = false,
    this.isDndActive = false,
  });
}

/// Bridge tipis ke kunci aplikasi native: Screen Time di iOS, overlay di
/// Android.
///
/// Dua platform memakai channel yang sama (`app.qurafy.quran/focus_lock`). Yang
/// berbeda cuma satu: iOS mengunci daftar aplikasi pilihan user, Android
/// mengunci semua aplikasi lain sekaligus. Perbedaan itu dibaca lewat
/// [requiresSelection], bukan lewat cabang `Platform.isX` di pemanggil.
///
/// Setiap kegagalan diteruskan ke Dart sebagai `PlatformException`. Berbeda
/// dengan `LiveActivityService`, service ini **tidak** menelan error: shield
/// yang gagal dipasang adalah kegagalan fitur yang harus terlihat, bukan
/// dekorasi best-effort.
@lazySingleton
class FocusLockService {
  static const MethodChannel _channel = MethodChannel(
    AppIdentity.focusLockChannel,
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

  /// Benar kalau shield butuh daftar aplikasi tersimpan sebelum bisa dipasang.
  ///
  /// Hanya iOS: `FamilyActivityPicker` milik sistem dan hasilnya disimpan
  /// sebagai selection blob. Android mengunci semua aplikasi lain sekaligus,
  /// jadi tidak ada yang perlu dipilih lebih dulu.
  bool get requiresSelection => _isIos;

  /// Meminta otorisasi mengunci aplikasi, mengembalikan salah satu nilai
  /// `FocusLockAuthStatus`.
  ///
  /// Di Android tidak ada dialog izin: hasilnya dibaca dari izin overlay yang
  /// sudah dipegang user. `notDetermined` berarti izin itu belum ada.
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
        message: 'App selection is only available on iOS.',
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

  /// Memasang kunci menyeluruh di Android: semua aplikasi lain dikunci, service
  /// penjaga yang menggambar overlay dinyalakan, dan Jangan Ganggu ikut menyala.
  ///
  /// Tidak ada daftar package yang dikirim, karena tidak ada yang dipilih:
  /// semuanya dikunci.
  ///
  /// DND tidak pernah menggagalkan pemasangan ini: izinnya bisa saja belum ada,
  /// dan sesi baca tidak boleh batal karenanya (D-AD-7). Keadaannya dilaporkan
  /// terpisah lewat [getStatus].
  ///
  /// Melempar `PlatformException` dengan code `AUTH_DENIED` atau
  /// `UNSUPPORTED_OS`.
  Future<bool> applyShieldPackages() async {
    if (_isUnavailable) throw _unsupportedException();

    final applied = await _channel.invokeMethod<bool>('applyShield');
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
  ///
  /// Di Android arti `isSelectionValid` bergeser: bukan lagi "ada daftar
  /// aplikasi tersimpan", melainkan "service penjaga benar-benar sedang jalan".
  /// Mode kunci menyeluruh tidak punya daftar aplikasi untuk divalidasi, jadi
  /// tidak ada pilihan yang bisa jadi tidak valid di sana (roadmap §7).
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
      isDndGranted: raw?['dndGranted'] == true,
      isDndActive: raw?['dndActive'] == true,
    );
  }

  /// Membuka layar izin overlay untuk Qurafy. **Hanya Android.**
  Future<void> openOverlaySettings() async {
    if (_isDisabled || !_isAndroid) throw _unsupportedException();

    await _channel.invokeMethod<void>('openOverlaySettings');
  }

  /// Membuka layar izin Jangan Ganggu di Pengaturan Android. **Hanya Android.**
  ///
  /// Izin ini juga tidak punya dialog runtime, jadi pintasan yang sama
  /// dibutuhkan seperti izin overlay.
  Future<void> openDndSettings() async {
    if (_isDisabled || !_isAndroid) throw _unsupportedException();

    await _channel.invokeMethod<void>('openDndSettings');
  }

  /// Dipakai untuk dua sebab yang bagi pemanggil sama saja: platform bukan
  /// iOS/Android, versinya di bawah minimum, atau fiturnya sedang dimatikan
  /// saklar rilis.
  PlatformException _unsupportedException() => PlatformException(
    code: 'UNSUPPORTED_OS',
    message: 'App locking is not available on this device.',
  );
}
