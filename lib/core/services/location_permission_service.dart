import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Meminta izin akses lokasi di tingkat sistem.
///
/// Serupa dengan [NotificationPermissionService]: lapisan tipis di atas
/// `geolocator` agar halaman onboarding tidak bergantung langsung pada plugin.
class LocationPermissionService {
  const LocationPermissionService._();

  /// Meminta izin lokasi bila belum diberikan, lalu mengembalikan `true` bila
  /// izin akhirnya tersedia (whileInUse/always). Kegagalan apa pun (ditolak,
  /// layanan lokasi mati, plugin error) menghasilkan `false` — halaman tidak
  /// boleh berhenti karenanya.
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
}
