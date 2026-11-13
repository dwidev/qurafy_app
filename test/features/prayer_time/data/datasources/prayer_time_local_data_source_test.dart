import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/services/location_service.dart';
import 'package:qurafy_app/features/prayer_time/data/datasources/prayer_time_local_data_source.dart';

void main() {
  late PrayerTimeLocalDataSourceImpl dataSource;

  setUp(() {
    dataSource = PrayerTimeLocalDataSourceImpl(LocationService());
  });

  group('PrayerTimeLocalDataSource', () {
    test('shifts terbit 2 minutes earlier than plain sunrise (ihtiyat)', () {
      final coordinates = Coordinates(-6.2088, 106.8456);
      final day = DateComponents.from(DateTime(2026, 11, 13));
      final plainParams = CalculationMethod.singapore.getParameters()
        ..fajrAngle = 20.0
        ..ishaAngle = 18.0
        ..madhab = Madhab.shafi;

      final plain = PrayerTimes(coordinates, day, plainParams);
      final kemenag = PrayerTimes(
        coordinates,
        day,
        dataSource.getKemenagParameters(),
      );

      expect(kemenag.sunrise.difference(plain.sunrise).inMinutes, -2);
      expect(kemenag.fajr.difference(plain.fajr).inMinutes, 2);
    });

    test(
      'calculates accurate prayer times with default Kemenag parameters',
      () async {
        final schedule = await dataSource.calculateSchedule();

        expect(schedule.locationName, isNotEmpty);
        expect(schedule.subuh.hour, inInclusiveRange(4, 6));
        expect(schedule.dzuhur.hour, inInclusiveRange(11, 13));
        expect(schedule.ashar.hour, inInclusiveRange(14, 17));
        expect(schedule.maghrib.hour, inInclusiveRange(17, 19));
        expect(schedule.isya.hour, inInclusiveRange(18, 21));
        expect(schedule.timeRemainingToNext.isNegative, false);
      },
    );
  });
}
