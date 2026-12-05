import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/localization/localized_copy.dart';
import 'package:qurafy_app/features/habit_tracker/data/datasources/habit_reminder_scheduler_local_data_source.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/repositories/habit_reminder_scheduler.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart';

class _RecordingScheduler implements HabitReminderScheduler {
  String? syncedLanguage;
  String? refreshedLanguage;

  @override
  Future<void> sync(
    List<Habit> habits, {
    required DateTime now,
    required String language,
  }) async {
    syncedLanguage = language;
  }

  @override
  Future<void> refreshChannels({required String language}) async {
    refreshedLanguage = language;
  }

  @override
  Future<void> cancelAll() async {}
}

void main() {
  group('SyncHabitRemindersUseCase', () {
    test('meneruskan bahasa dari params ke penjadwal', () async {
      final scheduler = _RecordingScheduler();
      final useCase = SyncHabitRemindersUseCase(scheduler);

      await useCase(
        SyncHabitRemindersParams(
          habits: const [],
          now: DateTime(2026, 12, 5),
          language: 'en',
        ),
      );

      expect(scheduler.syncedLanguage, 'en');
    });
  });

  group('kanal pengingat habit', () {
    test('id kanal tetap sama saat nama mengikuti bahasa', () async {
      final indonesian = HabitReminderSchedulerLocalDataSource.channelFor(
        await localizationsFor('id'),
      );
      final english = HabitReminderSchedulerLocalDataSource.channelFor(
        await localizationsFor('en'),
      );

      expect(indonesian.id, HabitReminderSchedulerLocalDataSource.channelId);
      expect(english.id, HabitReminderSchedulerLocalDataSource.channelId);
      expect(indonesian.id, english.id);
      expect(indonesian.name, isNot(english.name));
      expect(indonesian.description, isNot(english.description));
    });
  });
}
