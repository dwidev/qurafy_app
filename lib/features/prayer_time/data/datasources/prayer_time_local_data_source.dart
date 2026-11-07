import 'package:adhan/adhan.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/prayer_schedule.dart';
import '../models/prayer_schedule_model.dart';

abstract class PrayerTimeLocalDataSource {
  Future<PrayerScheduleModel> calculateSchedule();

  Future<List<PrayerScheduleModel>> calculateWeekSchedule({int days = 7});
}

class _ResolvedLocation {
  const _ResolvedLocation(this.latitude, this.longitude, this.city);

  final double latitude;
  final double longitude;
  final String city;
}

@LazySingleton(as: PrayerTimeLocalDataSource)
class PrayerTimeLocalDataSourceImpl implements PrayerTimeLocalDataSource {
  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;
  static const String defaultCity = 'Jakarta, ID';

  static const Duration _locationCacheTtl = Duration(minutes: 10);

  _ResolvedLocation? _cachedLocation;
  DateTime? _cachedAt;

  CalculationParameters getKemenagParameters() {
    final params = CalculationMethod.singapore.getParameters();
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = Madhab.shafi;

    params.adjustments.fajr = 2;
    params.adjustments.dhuhr = 2;
    params.adjustments.asr = 2;
    params.adjustments.maghrib = 2;
    params.adjustments.isha = 2;

    return params;
  }

  @override
  Future<PrayerScheduleModel> calculateSchedule() async {
    final now = DateTime.now();
    final location = await _resolveLocation();
    return _buildSchedule(location, now, now);
  }

  @override
  Future<List<PrayerScheduleModel>> calculateWeekSchedule({
    int days = 7,
  }) async {
    final now = DateTime.now();
    final location = await _resolveLocation();
    final today = DateTime(now.year, now.month, now.day);

    return [
      for (var index = 0; index < days; index++)
        _buildSchedule(location, today.add(Duration(days: index)), now),
    ];
  }

  /// Koordinat dipakai bersama oleh jadwal hari ini dan jadwal mingguan, jadi
  /// hasil GPS disimpan sebentar agar satu siklus muat tidak menembak GPS dua
  /// kali. TTL pendek supaya perpindahan kota tetap terdeteksi.
  Future<_ResolvedLocation> _resolveLocation() async {
    final cached = _cachedLocation;
    final cachedAt = _cachedAt;
    if (cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _locationCacheTtl) {
      return cached;
    }

    double lat = defaultLat;
    double lng = defaultLng;
    String cityName = defaultCity;

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 4),
            ),
          );
          lat = position.latitude;
          lng = position.longitude;

          final geocoding = Geocoding();
          final placemarks = await geocoding.placemarkFromCoordinates(lat, lng);
          if (placemarks.isNotEmpty) {
            final place = placemarks.first;
            final city =
                place.subAdministrativeArea ??
                place.locality ??
                place.administrativeArea ??
                'Indonesia';
            final country = place.isoCountryCode ?? 'ID';
            cityName = '$city, $country';
          }
        }
      }
    } catch (_) {
      // Fallback default Jakarta jika GPS gagal / ditolak / timeout
    }

    final resolved = _ResolvedLocation(lat, lng, cityName);
    _cachedLocation = resolved;
    _cachedAt = DateTime.now();
    return resolved;
  }

  PrayerScheduleModel _buildSchedule(
    _ResolvedLocation location,
    DateTime day,
    DateTime now,
  ) {
    final coordinates = Coordinates(location.latitude, location.longitude);
    final params = getKemenagParameters();
    final prayerTimes = PrayerTimes(
      coordinates,
      DateComponents.from(day),
      params,
    );

    final next = prayerTimes.nextPrayerByDateTime(now);
    PrayerType nextType = PrayerType.subuh;
    String nextName = 'Subuh';
    DateTime nextTime = prayerTimes.fajr;

    switch (next) {
      case Prayer.fajr:
        nextType = PrayerType.subuh;
        nextName = 'Subuh';
        nextTime = prayerTimes.fajr;
        break;
      case Prayer.sunrise:
        nextType = PrayerType.terbit;
        nextName = 'Terbit';
        nextTime = prayerTimes.sunrise;
        break;
      case Prayer.dhuhr:
        nextType = PrayerType.dzuhur;
        nextName = 'Dzuhur';
        nextTime = prayerTimes.dhuhr;
        break;
      case Prayer.asr:
        nextType = PrayerType.ashar;
        nextName = 'Ashar';
        nextTime = prayerTimes.asr;
        break;
      case Prayer.maghrib:
        nextType = PrayerType.maghrib;
        nextName = 'Maghrib';
        nextTime = prayerTimes.maghrib;
        break;
      case Prayer.isha:
        nextType = PrayerType.isya;
        nextName = 'Isya';
        nextTime = prayerTimes.isha;
        break;
      case Prayer.none:
        final tomorrow = day.add(const Duration(days: 1));
        final tomorrowTimes = PrayerTimes(
          coordinates,
          DateComponents.from(tomorrow),
          params,
        );
        nextType = PrayerType.subuh;
        nextName = 'Subuh';
        nextTime = tomorrowTimes.fajr;
        break;
    }

    var diff = nextTime.difference(now);
    if (diff.isNegative) diff = Duration.zero;

    return PrayerScheduleModel(
      locationName: location.city,
      subuh: prayerTimes.fajr,
      terbit: prayerTimes.sunrise,
      dzuhur: prayerTimes.dhuhr,
      ashar: prayerTimes.asr,
      maghrib: prayerTimes.maghrib,
      isya: prayerTimes.isha,
      nextPrayer: nextType,
      nextPrayerName: nextName,
      nextPrayerTime: nextTime,
      timeRemainingToNext: diff,
    );
  }
}
