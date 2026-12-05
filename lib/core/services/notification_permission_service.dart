import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../storage/qurafy_preference_store.dart';

class NotificationPermissionService {
  const NotificationPermissionService._();

  /// Pernah meminta izin. Setelah ini, membuka aplikasi lagi tidak memunculkan
  /// dialog kedua (Android/iOS tidak akan menampilkannya lagi setelah dijawab).
  static const String askedKey = 'notification_permission_asked';

  /// Request izin notifikasi di Android 13+ dan iOS.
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

  /// Logika yang dipisah dari plugin agar urutan "cek status → tandai sudah
  /// ditanya → minta" bisa diuji tanpa dialog sistem.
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
        // Ditulis sebelum request: dialog bisa ditutup paksa tanpa memberi
        // jawaban yang bisa dibaca ulang, dan menanyakannya lagi tidak akan
        // memunculkan dialog baru.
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
  ///
  /// Izin ini bukan pilihan produk: punya izin tidak menyalakan pengingat,
  /// dan tidak punya izin berarti pengingat tidak mungkin tiba — dalam
  /// keadaan itu layar pengaturan mengarahkan pengguna ke pengaturan sistem
  /// alih-alih menyalakan sesuatu yang tidak akan datang.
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

  /// Membuka pengaturan notifikasi aplikasi di sistem.
  static Future<void> openSystemSettings() async {
    if (kIsWeb) return;

    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('[NotificationPermission] Error opening settings: $e');
    }
  }
}
