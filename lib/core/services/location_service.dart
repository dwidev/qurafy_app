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

/// Titik pengguna dari GPS beserta nama kotanya.
///
/// Tidak ada cache: setiap pemanggil memakai posisi terkini supaya perpindahan
/// kota langsung terdeteksi. Request yang datang bersamaan tetap digabung agar
/// GPS tidak ditembak berkali-kali.
@lazySingleton
class LocationService {
  static const Duration _geocodeTimeout = Duration(seconds: 2);

  Future<AppLocation?>? _inFlight;

  LocationService();

  /// `null` bila layanan lokasi mati atau izin ditolak; pemanggil yang
  /// memutuskan fallback-nya (jadwal sholat memakai Jakarta, arah kiblat
  /// berhenti dengan pesan error).
  Future<AppLocation?> resolve() {
    return _inFlight ??= _resolve().whenComplete(() {
      _inFlight = null;
    });
  }

  Future<AppLocation?> _resolve() async {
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

      final position = await _position();
      if (position == null) return null;

      return AppLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        name: await _cityName(position.latitude, position.longitude),
      );
    } catch (e) {
      return null;
    }
  }

  /// Fix baru dengan batas waktu, lalu posisi terakhir dari OS sebagai
  /// fallback. Di dalam ruangan, fix sering tidak selesai dalam empat detik;
  /// tanpa fallback ini jadwal langsung jatuh ke Jakarta. Posisi terakhir
  /// tidak disimpan aplikasi, jadi bukan cache milik Qurafy.
  Future<Position?> _position() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 4),
        ),
      );
    } catch (_) {
      return Geolocator.getLastKnownPosition();
    }
  }

  Future<String> _cityName(double latitude, double longitude) async {
    try {
      final placemarks = await Geocoding()
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(_geocodeTimeout);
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
