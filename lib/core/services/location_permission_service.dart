import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../storage/qurafy_preference_store.dart';

/// Meminta dan memeriksa izin akses lokasi di tingkat sistem.
///
/// Lapisan tipis di atas `geolocator` agar halaman onboarding tidak bergantung
/// langsung pada plugin dan status "belum diminta" bisa dibedakan dari
/// "ditolak" lewat [askedKey].
class LocationPermissionService {
  const LocationPermissionService._();

  /// Penanda bahwa izin lokasi pernah diminta agar status `denied` dari
  /// sistem bisa dibedakan antara belum diminta dan sudah ditolak.
  static const String askedKey = 'location_permission_asked';

  /// Apakah dialog izin lokasi pernah ditampilkan sebelumnya.
  static bool hasBeenAsked(QurafyPreferenceStore store) =>
      store.read<bool>(askedKey) ?? false;

  /// Membaca status izin lokasi saat ini tanpa memunculkan dialog sistem.
  static Future<LocationPermission> checkStatus() async {
    if (kIsWeb) return LocationPermission.unableToDetermine;

    try {
      return await Geolocator.checkPermission();
    } catch (e) {
      debugPrint('[LocationPermission] Error checking permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Meminta izin lokasi bila belum diberikan atau belum ditolak permanen.
  ///
  /// Mencatat [askedKey] sebelum dialog dibuka dan mengembalikan status akhir
  /// dari sistem. Tidak membuka dialog ulang bila izin sudah `whileInUse`,
  /// `always`, atau `deniedForever`.
  static Future<LocationPermission> requestStatus({
    required QurafyPreferenceStore store,
  }) async {
    if (kIsWeb) return LocationPermission.unableToDetermine;

    return requestStatusWith(
      store: store,
      readStatus: Geolocator.checkPermission,
      requestPermission: Geolocator.requestPermission,
    );
  }

  /// Logika pemeriksaan dan permintaan izin lokasi yang terpisah dari plugin
  /// agar mudah diuji tanpa saluran platform.
  @visibleForTesting
  static Future<LocationPermission> requestStatusWith({
    required QurafyPreferenceStore store,
    required Future<LocationPermission> Function() readStatus,
    required Future<LocationPermission> Function() requestPermission,
  }) async {
    try {
      final current = await readStatus();
      if (current == LocationPermission.whileInUse ||
          current == LocationPermission.always ||
          current == LocationPermission.deniedForever) {
        await store.write(askedKey, true);
        return current;
      }

      await store.write(askedKey, true);
      return await requestPermission();
    } catch (e) {
      debugPrint('[LocationPermission] Error requesting permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Meminta izin lokasi bila belum diberikan, lalu mengembalikan `true` bila
  /// izin akhirnya tersedia (`whileInUse` atau `always`).
  static Future<bool> requestAndCheck() async {
    if (kIsWeb) return false;

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      debugPrint('[LocationPermission] Error requesting permission: $e');
      return false;
    }
  }

  /// Membuka halaman pengaturan aplikasi sistem untuk mengubah izin lokasi.
  static Future<bool> openSystemSettings() async {
    if (kIsWeb) return false;

    try {
      return await Geolocator.openAppSettings();
    } catch (e) {
      debugPrint('[LocationPermission] Error opening settings: $e');
      return false;
    }
  }
}
