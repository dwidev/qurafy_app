import 'package:adhan/adhan.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/services/location_service.dart';
import '../../domain/entities/prayer_schedule.dart';
import '../models/prayer_schedule_model.dart';

abstract class PrayerTimeLocalDataSource {
  Future<PrayerScheduleModel> calculateSchedule();

  Future<List<PrayerScheduleModel>> calculateWeekSchedule({int days = 7});
}

@LazySingleton(as: PrayerTimeLocalDataSource)
class PrayerTimeLocalDataSourceImpl implements PrayerTimeLocalDataSource {
  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;
  static const String defaultCity = 'Jakarta, ID';

  final LocationService _locationService;

  const PrayerTimeLocalDataSourceImpl(this._locationService);

  /// Parameter Kemenag RI: Subuh 20°, Isya 18°, madzhab Syafi'i, plus ihtiyat 2
  /// menit. Terbit digeser -2 menit karena terbit menandai akhir waktu Subuh,
  /// jadi pembulatannya ke bawah.
  CalculationParameters getKemenagParameters() {
    final params = CalculationMethod.singapore.getParameters();
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = Madhab.shafi;

    params.adjustments.fajr = 2;
    params.adjustments.sunrise = -2;
    params.adjustments.dhuhr = 2;
    params.adjustments.asr = 2;
    params.adjustments.maghrib = 2;
    params.adjustments.isha = 2;

    return params;
  }

  @override
  Future<PrayerScheduleModel> calculateSchedule() async {
    final now = DateTime.now();
    final location = await _locationService.resolve();
    return _buildSchedule(location, now, now);
  }

  @override
  Future<List<PrayerScheduleModel>> calculateWeekSchedule({
    int days = 7,
  }) async {
    final now = DateTime.now();
    final location = await _locationService.resolve();
    final today = DateTime(now.year, now.month, now.day);

    return [
      for (var index = 0; index < days; index++)
        _buildSchedule(location, today.add(Duration(days: index)), now),
    ];
  }

  PrayerScheduleModel _buildSchedule(
    AppLocation? location,
    DateTime day,
    DateTime now,
  ) {
    final coordinates = Coordinates(
      location?.latitude ?? defaultLat,
      location?.longitude ?? defaultLng,
    );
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
      locationName: location?.name ?? defaultCity,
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
