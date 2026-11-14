import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_day.dart';
import '../../domain/entities/habit_entry_result.dart';
import '../../domain/entities/habit_reminder.dart';
import '../../domain/entities/prayer_entry_result.dart';
import '../../domain/repositories/habit_repository.dart';
import '../datasources/habit_reminder_local_data_source.dart';
import '../datasources/habit_remote_data_source.dart';

@LazySingleton(as: HabitRepository)
class HabitRepositoryImpl implements HabitRepository {
  final HabitRemoteDataSource _remoteDataSource;
  final HabitReminderLocalDataSource _reminderLocalDataSource;

  final _createdController = StreamController<Habit>.broadcast();
  final _updatedController = StreamController<Habit>.broadcast();
  final _deletedController = StreamController<String>.broadcast();
  final _entryController = StreamController<HabitEntryResult>.broadcast();

  HabitRepositoryImpl(this._remoteDataSource, this._reminderLocalDataSource);

  @override
  Stream<Habit> get onHabitCreated => _createdController.stream;

  @override
  Stream<Habit> get onHabitUpdated => _updatedController.stream;

  @override
  Stream<String> get onHabitDeleted => _deletedController.stream;

  @override
  Stream<HabitEntryResult> get onHabitEntryChanged => _entryController.stream;

  @override
  Future<HabitDay> getHabits({
    HabitStatus status = HabitStatus.active,
    DateTime? from,
    DateTime? to,
  }) async {
    final day = await _remoteDataSource.getHabits(
      status: status,
      from: from,
      to: to,
    );
    final reminders = _reminderLocalDataSource.readAll();
    if (reminders.isEmpty) return day;

    return HabitDay(
      prayers: day.prayers,
      habits: [
        for (final habit in day.habits)
          habit.copyWith(reminder: reminders[habit.id] ?? habit.reminder),
      ],
    );
  }

  @override
  Future<PrayerEntryResult> setPrayerDone({
    required String prayerKey,
    required DateTime date,
    required bool done,
  }) {
    return _remoteDataSource.setPrayerDone(
      prayerKey: prayerKey,
      date: date,
      done: done,
    );
  }

  @override
  Future<Habit> createHabit(Habit draft) async {
    Habit habit = await _remoteDataSource.createHabit(draft);
    final reminder = draft.reminder;
    if (reminder != null) {
      await _reminderLocalDataSource.write(habit.id, reminder);
      habit = habit.copyWith(reminder: reminder);
    }
    _createdController.add(habit);
    return habit;
  }

  @override
  Future<Habit> updateHabit(Habit habit) async {
    final updated = await _remoteDataSource.updateHabit(habit);
    final reminder = _reminderLocalDataSource.readAll()[updated.id];
    final merged = reminder == null
        ? updated
        : updated.copyWith(reminder: reminder);
    _updatedController.add(merged);
    return merged;
  }

  @override
  Future<HabitEntryResult> setHabitEntry({
    required String habitId,
    required DateTime date,
    required int value,
  }) async {
    final entry = await _remoteDataSource.setHabitEntry(
      habitId: habitId,
      date: date,
      value: value,
    );
    _entryController.add(entry);
    return entry;
  }

  @override
  Future<Habit> setHabitPinned({
    required String habitId,
    required bool isPinned,
  }) async {
    final habit = await _remoteDataSource.setHabitPinned(habitId, isPinned);
    _updatedController.add(habit);
    return habit;
  }

  @override
  Future<void> saveHabitReminder({
    required String habitId,
    required HabitReminder reminder,
  }) {
    return _reminderLocalDataSource.write(habitId, reminder);
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    await _remoteDataSource.deleteHabit(habitId);
    await _reminderLocalDataSource.remove(habitId);
    _deletedController.add(habitId);
  }
}
