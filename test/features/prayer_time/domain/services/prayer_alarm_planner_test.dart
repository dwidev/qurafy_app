import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/adhan_settings.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/services/prayer_alarm_planner.dart';

PrayerSchedule daySchedule(DateTime date) {
  DateTime at(int hour, int minute) =>
      DateTime(date.year, date.month, date.day, hour, minute);

  return PrayerSchedule(
    locationName: 'Jakarta, ID',
    subuh: at(4, 5),
    terbit: at(5, 23),
    dzuhur: at(11, 40),
    ashar: at(15, 0),
    maghrib: at(17, 51),
    isya: at(19, 4),
    nextPrayer: PrayerType.subuh,
    nextPrayerName: 'Subuh',
    nextPrayerTime: at(4, 5),
    timeRemainingToNext: const Duration(hours: 1),
  );
}

List<PrayerSchedule> week(DateTime start, {int days = 12}) {
  return [
    for (var index = 0; index < days; index++)
      daySchedule(start.add(Duration(days: index))),
  ];
}

void main() {
  final start = DateTime(2026, 11, 13);
  final now = DateTime(2026, 11, 13, 0, 30);

  group('PrayerAlarmPlanner', () {
    test('menjadwalkan 5 waktu selama 12 hari tanpa terbit', () {
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(enabled: true),
        now: now,
      );

      expect(alarms, hasLength(60));
      expect(
        alarms.every((alarm) => alarm.prayer != PrayerType.terbit),
        isTrue,
      );
      expect(
        alarms.map((alarm) => alarm.prayer).toSet(),
        AdhanSettings.fivePrayers,
      );
    });

    test('membuang waktu yang sudah lewat', () {
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(enabled: true),
        now: DateTime(2026, 11, 13, 12, 0),
      );

      expect(
        alarms.every(
          (alarm) => alarm.time.isAfter(DateTime(2026, 11, 13, 12, 0)),
        ),
        isTrue,
      );
      expect(
        alarms.where(
          (alarm) => alarm.time.day == 13 && alarm.prayer == PrayerType.dzuhur,
        ),
        isEmpty,
      );
    });

    test('sakelar induk mati menghasilkan daftar kosong', () {
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(enabled: false),
        now: now,
      );

      expect(alarms, isEmpty);
      expect(
        PrayerAlarmPlanner.nextAlarm(
          week(start),
          settings: const AdhanSettings(enabled: false),
          now: now,
        ),
        isNull,
      );
    });

    test('sakelar per waktu mengecualikan waktu yang dimatikan', () {
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(
          enabled: true,
          activePrayers: {
            PrayerType.dzuhur,
            PrayerType.ashar,
            PrayerType.maghrib,
            PrayerType.isya,
          },
        ),
        now: now,
      );

      expect(alarms, hasLength(48));
      expect(alarms.any((alarm) => alarm.prayer == PrayerType.subuh), isFalse);
    });

    test('id unik, stabil, dan berada di blok fitur', () {
      final first = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(enabled: true),
        now: now,
      );
      final second = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(enabled: true),
        now: now,
      );

      expect(first.map((alarm) => alarm.id).toSet(), hasLength(first.length));
      expect(
        first.map((alarm) => alarm.id).toList(),
        second.map((alarm) => alarm.id).toList(),
      );
      expect(
        first.every(
          (alarm) =>
              alarm.id >= PrayerAlarmPlanner.firstNotificationId &&
              alarm.id <= PrayerAlarmPlanner.lastNotificationId,
        ),
        isTrue,
      );
    });

    test('selalu urut waktu dan nextAlarm mengambil yang terdekat', () {
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start),
        settings: const AdhanSettings(enabled: true),
        now: now,
      );
      final next = PrayerAlarmPlanner.nextAlarm(
        week(start),
        settings: const AdhanSettings(enabled: true),
        now: now,
      );

      expect(next, isNotNull);
      expect(next!.time, alarms.first.time);
      for (var index = 1; index < alarms.length; index++) {
        expect(alarms[index].time.isBefore(alarms[index - 1].time), isFalse);
      }
    });

    test('membatasi jumlah alarm maksimum', () {
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start, days: 30),
        settings: const AdhanSettings(enabled: true),
        now: now,
        maxAlarms: 10,
      );

      expect(alarms, hasLength(10));
    });
  });

  group('isPlayable', () {
    final scheduledAt = DateTime(2026, 11, 17, 12, 0);

    test('masih diputar sampai 5 menit setelah jadwal', () {
      expect(
        PrayerAlarmPlanner.isPlayable(
          scheduledAt,
          scheduledAt.add(const Duration(minutes: 5)),
        ),
        isTrue,
      );
      expect(
        PrayerAlarmPlanner.isPlayable(
          scheduledAt,
          scheduledAt.add(const Duration(minutes: 6)),
        ),
        isFalse,
      );
      expect(PrayerAlarmPlanner.isPlayable(null, scheduledAt), isFalse);
    });

    test('melewati hari yang dikecualikan', () {
      final excludedDay = start.add(const Duration(days: 1));
      final alarms = PrayerAlarmPlanner.plan(
        days: week(start, days: 2),
        settings: const AdhanSettings(enabled: true),
        now: now,
        isExcluded: (date) =>
            date.year == excludedDay.year &&
            date.month == excludedDay.month &&
            date.day == excludedDay.day,
      );

      expect(alarms, hasLength(5));
      expect(alarms.every((alarm) => alarm.time.day == start.day), isTrue);
    });
  });
}
