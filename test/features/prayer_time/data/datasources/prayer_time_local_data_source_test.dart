import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/prayer_time/data/datasources/prayer_time_local_data_source.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';

void main() {
  late PrayerTimeLocalDataSourceImpl dataSource;

  setUp(() {
    dataSource = PrayerTimeLocalDataSourceImpl();
  });

  group('PrayerTimeLocalDataSource', () {
    test('calculates accurate prayer times with Kemenag parameters for Jakarta coordinates', () async {
      final testDate = DateTime(2026, 9, 11, 10, 0); // 10:00 AM WIB
      final schedule = await dataSource.calculateSchedule(
        customLat: -6.2088,
        customLng: 106.8456,
        customCity: 'Jakarta, ID',
        date: testDate,
      );

      expect(schedule.locationName, 'Jakarta, ID');
      expect(schedule.subuh.hour, inInclusiveRange(4, 5));
      expect(schedule.dzuhur.hour, inInclusiveRange(11, 12));
      expect(schedule.ashar.hour, inInclusiveRange(14, 16));
      expect(schedule.maghrib.hour, inInclusiveRange(17, 18));
      expect(schedule.isya.hour, inInclusiveRange(18, 20));

      // At 10:00 AM, next prayer should be Dzuhur
      expect(schedule.nextPrayer, PrayerType.dzuhur);
      expect(schedule.nextPrayerName, 'Dzuhur');
      expect(schedule.timeRemainingToNext.isNegative, false);
    });

    test(
      'calculates next prayer as tomorrow Subuh when time is after Isya',
      () async {
        final testDate = DateTime(2026, 9, 11, 23, 0); // 11:00 PM
        final schedule = await dataSource.calculateSchedule(
          customLat: -6.2088,
          customLng: 106.8456,
          customCity: 'Jakarta, ID',
          date: testDate,
        );

        expect(schedule.nextPrayer, PrayerType.subuh);
        expect(schedule.nextPrayerName, 'Subuh');
        expect(schedule.nextPrayerTime.isAfter(testDate), true);
        expect(schedule.timeRemainingToNext.isNegative, false);
      },
    );
  });
}
