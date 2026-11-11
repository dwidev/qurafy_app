import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

class AppLocation {
  const AppLocation({
    required this.latitude,
    required this.longitude,
    required this.name,
  });

  final double latitude;
  final double longitude;
  final String name;
}

/// Titik pengguna dari GPS beserta nama kotanya. Satu siklus muat (jadwal
/// sholat, arah kiblat) cukup menembak GPS sekali, jadi hasilnya disimpan
/// sebentar. TTL pendek supaya perpindahan kota tetap terdeteksi.
@lazySingleton
class LocationService {
  static const Duration _cacheTtl = Duration(minutes: 10);

  AppLocation? _cached;
  DateTime? _cachedAt;

  /// `null` bila layanan lokasi mati atau izin ditolak; pemanggil yang
  /// memutuskan fallback-nya (jadwal sholat memakai Jakarta, arah kiblat
  /// berhenti dengan pesan error).
  Future<AppLocation?> resolve() async {
    final cached = _cached;
    final cachedAt = _cachedAt;
    if (cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _cacheTtl) {
      return cached;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 4),
        ),
      );

      final resolved = AppLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        name: await _cityName(position.latitude, position.longitude),
      );
      _cached = resolved;
      _cachedAt = DateTime.now();
      return resolved;
    } catch (_) {
      return null;
    }
  }

  Future<String> _cityName(double latitude, double longitude) async {
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isEmpty) return 'Indonesia';

      final place = placemarks.first;
      final city =
          place.subAdministrativeArea ??
          place.locality ??
          place.administrativeArea ??
          'Indonesia';
      return '$city, ${place.isoCountryCode ?? 'ID'}';
    } catch (_) {
      return 'Indonesia';
    }
  }
}
