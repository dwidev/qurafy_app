import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';

void main() {
  group('PrayerSchedule Entity', () {
    final baseDate = DateTime(2026, 9, 11);
    final subuh = DateTime(2026, 9, 11, 4, 35);
    final terbit = DateTime(2026, 9, 11, 5, 50);
    final dzuhur = DateTime(2026, 9, 11, 11, 55);
    final ashar = DateTime(2026, 9, 11, 15, 10);
    final maghrib = DateTime(2026, 9, 11, 17, 55);
    final isya = DateTime(2026, 9, 11, 19, 5);

    final schedule = PrayerSchedule(
      locationName: 'Jakarta, ID',
      subuh: subuh,
      terbit: terbit,
      dzuhur: dzuhur,
      ashar: ashar,
      maghrib: maghrib,
      isya: isya,
      nextPrayer: PrayerType.dzuhur,
      nextPrayerName: 'Dzuhur',
      nextPrayerTime: dzuhur,
      timeRemainingToNext: const Duration(hours: 2, minutes: 30),
    );

    test('formatDuration formats hours and minutes correctly', () {
      expect(PrayerSchedule.formatDuration(const Duration(minutes: 45)), '45m');
      expect(
        PrayerSchedule.formatDuration(const Duration(hours: 1, minutes: 15)),
        '1j 15m',
      );
      expect(
        PrayerSchedule.formatDuration(const Duration(hours: 7, minutes: 0)),
        '7j 0m',
      );
    });

    test('countdownFormatted returns formatted time remaining', () {
      expect(schedule.countdownFormatted, '2j 30m');
    });

    test('getFormattedTime returns correct HH:mm string', () {
      expect(schedule.getFormattedTime(PrayerType.subuh), '04:35');
      expect(schedule.getFormattedTime(PrayerType.terbit), '05:50');
      expect(schedule.getFormattedTime(PrayerType.dzuhur), '11:55');
      expect(schedule.getFormattedTime(PrayerType.ashar), '15:10');
      expect(schedule.getFormattedTime(PrayerType.maghrib), '17:55');
      expect(schedule.getFormattedTime(PrayerType.isya), '19:05');
    });

    test(
      'timeRemainingUntil calculates duration until specific prayer correctly',
      () {
        final now = DateTime(2026, 9, 11, 10, 0); // 10:00 AM
        final diffDzuhur = schedule.timeRemainingUntil(PrayerType.dzuhur, now);
        expect(diffDzuhur, const Duration(hours: 1, minutes: 55));

        final diffSubuhPassed = schedule.timeRemainingUntil(
          PrayerType.subuh,
          now,
        );
        // Passed today, so it calculates to tomorrow's subuh (2026-09-12 04:35 - 2026-09-11 10:00 = 18h 35m)
        expect(diffSubuhPassed, const Duration(hours: 18, minutes: 35));
      },
    );

    test('getRemainingFormattedUntil formats correctly', () {
      final now = DateTime(2026, 9, 11, 10, 0);
      expect(
        schedule.getRemainingFormattedUntil(PrayerType.dzuhur, now),
        '1j 55m',
      );
    });

    test('getActivePrayerPeriod determines correct period based on 60 min threshold', () {
      // 03:00 (more than 60 mins before Subuh 04:35) -> Isya
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 3, 0)),
        PrayerType.isya,
      );

      // 04:00 (within 60 mins before Subuh 04:35) -> Subuh
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 4, 0)),
        PrayerType.subuh,
      );

      // 08:00 (more than 60 mins before Dzuhur 11:55) -> Subuh
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 8, 0)),
        PrayerType.subuh,
      );

      // 11:00 (within 60 mins before Dzuhur 11:55) -> Dzuhur
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 11, 0)),
        PrayerType.dzuhur,
      );

      // 13:00 (more than 60 mins before Ashar 15:10) -> Dzuhur
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 13, 0)),
        PrayerType.dzuhur,
      );

      // 14:30 (within 60 mins before Ashar 15:10) -> Ashar
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 14, 30)),
        PrayerType.ashar,
      );

      // 16:00 (more than 60 mins before Maghrib 17:55) -> Ashar
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 16, 0)),
        PrayerType.ashar,
      );

      // 17:15 (within 60 mins before Maghrib 17:55) -> Maghrib
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 17, 15)),
        PrayerType.maghrib,
      );

      // 18:00 (more than 60 mins before Isya 19:05) -> Maghrib
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 18, 0)),
        PrayerType.maghrib,
      );

      // 18:30 (within 60 mins before Isya 19:05) -> Isya
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 18, 30)),
        PrayerType.isya,
      );

      // 21:00 (after Isya, more than 60 mins before tomorrow's Subuh) -> Isya
      expect(
        schedule.getActivePrayerPeriod(DateTime(2026, 9, 11, 21, 0)),
        PrayerType.isya,
      );
    });

    test('recalculateRemaining updates next prayer and remaining duration', () {
      final now = DateTime(2026, 9, 11, 10, 0);
      final updated = schedule.recalculateRemaining(now);
      expect(updated.nextPrayer, PrayerType.dzuhur);
      expect(updated.nextPrayerName, 'Dzuhur');
      expect(
        updated.timeRemainingToNext,
        const Duration(hours: 1, minutes: 55),
      );
    });

    test('recalculateRemaining after Isya points to tomorrow Subuh', () {
      final now = DateTime(2026, 9, 11, 22, 0);
      final updated = schedule.recalculateRemaining(now);
      expect(updated.nextPrayer, PrayerType.subuh);
      expect(updated.nextPrayerName, 'Subuh');
      expect(
        updated.timeRemainingToNext,
        const Duration(hours: 6, minutes: 35),
      );
    });
  });
}
