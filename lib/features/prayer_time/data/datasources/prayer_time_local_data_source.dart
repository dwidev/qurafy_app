import 'package:adhan/adhan.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/prayer_schedule.dart';
import '../models/prayer_schedule_model.dart';

abstract class PrayerTimeLocalDataSource {
  Future<PrayerScheduleModel> calculateSchedule({
    double? customLat,
    double? customLng,
    String? customCity,
    DateTime? date,
  });
}

@LazySingleton(as: PrayerTimeLocalDataSource)
class PrayerTimeLocalDataSourceImpl implements PrayerTimeLocalDataSource {
  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;
  static const String defaultCity = 'Jakarta, ID';

  CalculationParameters getKemenagParameters() {
    final params = CalculationMethod.singapore.getParameters();
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = Madhab.shafi;

    // Safety margin ihtiyat Kemenag RI (+2 menit)
    params.adjustments.fajr = 2;
    params.adjustments.dhuhr = 2;
    params.adjustments.asr = 2;
    params.adjustments.maghrib = 2;
    params.adjustments.isha = 2;

    return params;
  }

  @override
  Future<PrayerScheduleModel> calculateSchedule({
    double? customLat,
    double? customLng,
    String? customCity,
    DateTime? date,
  }) async {
    double lat = customLat ?? defaultLat;
    double lng = customLng ?? defaultLng;
    String cityName = customCity ?? defaultCity;

    if (customLat == null || customLng == null) {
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
              desiredAccuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 4),
            );
            lat = position.latitude;
            lng = position.longitude;

            final geocoding = Geocoding();
            final placemarks = await geocoding.placemarkFromCoordinates(
              lat,
              lng,
            );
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
    }

    final coordinates = Coordinates(lat, lng);
    final params = getKemenagParameters();
    final now = date ?? DateTime.now();
    final dateComponents = DateComponents.from(now);

    final prayerTimes = PrayerTimes(coordinates, dateComponents, params);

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
        final tomorrow = now.add(const Duration(days: 1));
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

    Duration diff = nextTime.difference(now);
    if (diff.isNegative) diff = Duration.zero;

    return PrayerScheduleModel(
      locationName: cityName,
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
