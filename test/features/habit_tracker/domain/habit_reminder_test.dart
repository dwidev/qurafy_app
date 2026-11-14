import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qurafy_app/features/habit_tracker/data/datasources/habit_reminder_local_data_source.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_reminder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  group('HabitReminderLocalDataSource', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('menyimpan dan menghapus pengingat per habit', () async {
      final prefs = await SharedPreferences.getInstance();
      final source = HabitReminderLocalDataSource(prefs);

      await source.write(
        'habit-1',
        const HabitReminder(
          enabled: true,
          time: HabitReminderTime(hour: 6, minute: 30),
        ),
      );
      expect(source.readAll()['habit-1']?.enabled, isTrue);
      expect(source.readAll()['habit-1']?.time.label, '06:30');

      await source.write(
        'habit-1',
        const HabitReminder(
          enabled: false,
          time: HabitReminderTime(hour: 6, minute: 30),
        ),
      );
      expect(source.readAll()['habit-1']?.enabled, isFalse);
      expect(source.readAll()['habit-1']?.time.label, '06:30');

      await source.remove('habit-1');
      expect(source.readAll(), isEmpty);
    });
  });
}
