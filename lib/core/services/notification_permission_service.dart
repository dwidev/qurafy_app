import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../storage/qurafy_preference_store.dart';

/// Mengelola pemeriksaan dan permintaan izin notifikasi di Android 13+ dan iOS.
class NotificationPermissionService {
  const NotificationPermissionService._();

  /// Kanal native khusus layar notifikasi aplikasi (bukan app details umum).
  static const MethodChannel _notificationSettingsChannel = MethodChannel(
    'app.qurafy.quran/notification_settings',
  );

  /// Penanda bahwa izin notifikasi pernah diminta agar status `denied` bisa
  /// dibedakan antara belum diminta dan ditolak, serta mencegah dialog ganda.
  static const String askedKey = 'notification_permission_asked';

  /// Apakah dialog izin notifikasi pernah ditampilkan sebelumnya.
  static bool hasBeenAsked(QurafyPreferenceStore store) =>
      store.read<bool>(askedKey) ?? false;

  /// Membaca status izin notifikasi sistem saat ini tanpa memunculkan dialog.
  ///
  /// Pada Android di bawah 13, `permission_handler` mengembalikan `granted`
  /// selama notifikasi aplikasi aktif di sistem.
  static Future<PermissionStatus> checkStatus() async {
    if (kIsWeb) return PermissionStatus.denied;

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        return await Permission.notification.status;
      }
    } catch (e) {
      debugPrint('[NotificationPermission] Error reading status: $e');
    }

    return PermissionStatus.denied;
  }

  /// Meminta izin notifikasi di Android 13+ dan iOS lalu mengembalikan status
  /// akhir dari sistem.
  ///
  /// Tidak membuka dialog bila status sudah diberikan, ditolak permanen, atau
  /// dibatasi sistem. Mencatat [askedKey] sebelum membuka dialog.
  static Future<PermissionStatus> requestStatus({
    required QurafyPreferenceStore store,
  }) async {
    if (kIsWeb) return PermissionStatus.denied;

    return requestStatusWith(
      isMobile: Platform.isAndroid || Platform.isIOS,
      store: store,
      readStatus: () => Permission.notification.status,
      requestPermission: () => Permission.notification.request(),
    );
  }

  /// Logika permintaan status notifikasi yang terpisah dari plugin agar dapat
  /// diuji untuk skenario Android 13+ dan iOS tanpa dialog sistem.
  @visibleForTesting
  static Future<PermissionStatus> requestStatusWith({
    required bool isMobile,
    required QurafyPreferenceStore store,
    required Future<PermissionStatus> Function() readStatus,
    required Future<PermissionStatus> Function() requestPermission,
  }) async {
    if (!isMobile) return PermissionStatus.denied;

    try {
      final current = await readStatus();
      if (current.isGranted ||
          current.isLimited ||
          current.isProvisional ||
          current.isPermanentlyDenied ||
          current.isRestricted) {
        await store.write(askedKey, true);
        return current;
      }

      await store.write(askedKey, true);
      final result = await requestPermission();
      debugPrint('[NotificationPermission] Status: $result');
      return result;
    } catch (e) {
      debugPrint(
        '[NotificationPermission] Error requesting notification permission: $e',
      );
      return PermissionStatus.denied;
    }
  }

  /// Request izin notifikasi sekali pakai di Android 13+ dan iOS.
  ///
  /// Mengembalikan `true` bila dialog sistem benar-benar dibuka. Izin yang
  /// sudah dijawab sebelumnya (ditolak permanen, diberikan, atau sudah pernah
  /// ditanyakan) dilewati.
  static Future<bool> requestNotificationPermission({
    required QurafyPreferenceStore store,
  }) {
    if (kIsWeb) return Future.value(false);

    return requestIfNeeded(
      isMobile: Platform.isAndroid || Platform.isIOS,
      store: store,
      readStatus: () => Permission.notification.status,
      requestPermission: () => Permission.notification.request(),
    );
  }

  /// Status izin saat ini, dipakai UI yang perlu memutuskan sebelum meminta.
  static Future<PermissionStatus> status() => Permission.notification.status;

  /// Permintaan izin eksplisit dari UI (bukan alur startup). Tidak memakai
  /// kunci `askedKey` karena pengguna memang meminta lewat dialog.
  static Future<PermissionStatus> requestNow() =>
      Permission.notification.request();

  /// Logika yang dipisah dari plugin agar urutan cek status, tandai sudah
  /// ditanya, lalu minta bisa diuji tanpa dialog sistem.
  @visibleForTesting
  static Future<bool> requestIfNeeded({
    required bool isMobile,
    required QurafyPreferenceStore store,
    required Future<PermissionStatus> Function() readStatus,
    required Future<PermissionStatus> Function() requestPermission,
  }) async {
    if (!isMobile) return false;
    if (store.read<bool>(askedKey) ?? false) return false;

    try {
      final status = await readStatus();
      if (status.isGranted ||
          status.isLimited ||
          status.isProvisional ||
          status.isPermanentlyDenied ||
          status.isRestricted) {
        await store.write(askedKey, true);
        return false;
      }

      if (status.isDenied) {
        await store.write(askedKey, true);
        final result = await requestPermission();
        debugPrint('[NotificationPermission] Status: $result');
        return true;
      }
    } catch (e) {
      debugPrint(
        '[NotificationPermission] Error requesting notification permission: $e',
      );
    }

    return false;
  }

  /// Apakah izin notifikasi sudah diberikan di tingkat sistem.
  static Future<bool> isGranted() async {
    if (kIsWeb) return false;

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        return await Permission.notification.isGranted;
      }
    } catch (e) {
      debugPrint('[NotificationPermission] Error reading status: $e');
    }

    return false;
  }

  /// Membuka langsung layar pengaturan notifikasi aplikasi di sistem.
  ///
  /// Android memakai ACTION_APP_NOTIFICATION_SETTINGS, iOS memakai
  /// openNotificationSettingsURLString. Bila kanal khusus tidak tersedia,
  /// jatuh ke [openAppSettings] (app details umum).
  static Future<bool> openSystemSettings() async {
    if (kIsWeb) return false;

    try {
      await _notificationSettingsChannel.invokeMethod<void>(
        'openNotificationSettings',
      );
      return true;
    } on PlatformException catch (e) {
      debugPrint(
        '[NotificationPermission] notification settings unavailable: $e',
      );
    } on MissingPluginException catch (e) {
      debugPrint('[NotificationPermission] channel missing: $e');
    }

    try {
      return await openAppSettings();
    } catch (e) {
      debugPrint('[NotificationPermission] Error opening settings: $e');
      return false;
    }
  }
}
