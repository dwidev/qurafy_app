import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:qurafy_app/core/services/location_service.dart';
import 'package:qurafy_app/features/prayer_time/data/datasources/prayer_time_local_data_source.dart';

void main() {
  late PrayerTimeLocalDataSourceImpl dataSource;

  setUpAll(tz_data.initializeTimeZones);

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

        // Jadwal dihitung untuk Jakarta. Bandingkan jamnya di zona Jakarta,
        // bukan zona mesin, supaya hasilnya sama di runner UTC.
        final jakarta = tz.getLocation('Asia/Jakarta');
        int jakartaHour(DateTime time) =>
            tz.TZDateTime.from(time, jakarta).hour;

        expect(schedule.locationName, isNotEmpty);
        expect(jakartaHour(schedule.subuh), inInclusiveRange(4, 6));
        expect(jakartaHour(schedule.dzuhur), inInclusiveRange(11, 13));
        expect(jakartaHour(schedule.ashar), inInclusiveRange(14, 17));
        expect(jakartaHour(schedule.maghrib), inInclusiveRange(17, 19));
        expect(jakartaHour(schedule.isya), inInclusiveRange(18, 21));
        expect(schedule.timeRemainingToNext.isNegative, false);
      },
    );
  });
}
