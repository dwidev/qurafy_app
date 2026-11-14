import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_reminder.dart';

void main() {
  group('HabitReminderTime', () {
    test('parse dan format jam 24 jam', () {
      expect(HabitReminderTime.tryParse('00:00')?.label, '00:00');
      expect(HabitReminderTime.tryParse('23:59')?.label, '23:59');
    });

    test('menolak format di luar HH:mm', () {
      expect(HabitReminderTime.tryParse(null), isNull);
      expect(HabitReminderTime.tryParse('24:00'), isNull);
      expect(HabitReminderTime.tryParse('7:30'), isNull);
      expect(HabitReminderTime.tryParse('05:60'), isNull);
    });
  });

  group('nextHabitReminderOccurrence', () {
    const reminder = HabitReminderTime(hour: 5, minute: 0);

    test('hari ini bila jam belum lewat dan belum selesai', () {
      final next = nextHabitReminderOccurrence(
        time: reminder,
        now: DateTime(2026, 11, 14, 4, 30),
        doneToday: false,
      );
      expect(next, DateTime(2026, 11, 14, 5, 0));
    });

    test('besok bila jam sudah lewat', () {
      final next = nextHabitReminderOccurrence(
        time: reminder,
        now: DateTime(2026, 11, 14, 5, 1),
        doneToday: false,
      );
      expect(next, DateTime(2026, 11, 15, 5, 0));
    });

    test('besok bila habit sudah selesai hari ini', () {
      final next = nextHabitReminderOccurrence(
        time: reminder,
        now: DateTime(2026, 11, 14, 4, 0),
        doneToday: true,
      );
      expect(next, DateTime(2026, 11, 15, 5, 0));
    });

    test('tepat di menit alarm dihitung sudah lewat', () {
      final next = nextHabitReminderOccurrence(
        time: reminder,
        now: DateTime(2026, 11, 14, 5, 0),
        doneToday: false,
      );
      expect(next, DateTime(2026, 11, 15, 5, 0));
    });
  });
}
