import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/hifz/domain/hifz_schedule.dart';

void main() {
  group('buildHifzSchedule', () {
    test('satu ayat per hari saat tempo sama dengan jumlah ayat', () {
      final schedule = buildHifzSchedule(totalVerses: 30, targetDays: 30);

      expect(schedule.ayatPerDay, 1);
      expect(schedule.totalDays, 30);
      expect(schedule.days.first.startAyah, 1);
      expect(schedule.days.last.endAyah, 30);
    });

    test('membulatkan ke atas dan hari terakhir lebih pendek', () {
      final schedule = buildHifzSchedule(totalVerses: 30, targetDays: 7);

      expect(schedule.ayatPerDay, 5);
      expect(schedule.totalDays, 6);
      expect(schedule.days.last.startAyah, 26);
      expect(schedule.days.last.endAyah, 30);
    });

    test('tempo lebih longgar selesai lebih awal, tanpa hari kosong', () {
      final schedule = buildHifzSchedule(totalVerses: 30, targetDays: 90);

      expect(schedule.ayatPerDay, 1);
      expect(schedule.totalDays, 30);
      expect(schedule.days.every((d) => d.ayatCount == 1), isTrue);
    });

    test('rentang ayat tidak pernah melewati total ayat', () {
      final schedule = buildHifzSchedule(totalVerses: 11, targetDays: 4);

      expect(schedule.days.last.endAyah, 11);
      for (final day in schedule.days) {
        expect(day.endAyah, lessThanOrEqualTo(11));
        expect(day.startAyah, lessThanOrEqualTo(day.endAyah));
      }
    });

    test('menolak total ayat kosong', () {
      expect(
        () => buildHifzSchedule(totalVerses: 0, targetDays: 30),
        throwsArgumentError,
      );
    });
  });
}
