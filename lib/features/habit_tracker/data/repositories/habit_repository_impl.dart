import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_day.dart';
import '../../domain/entities/habit_entry_result.dart';
import '../../domain/entities/prayer_entry_result.dart';
import '../../domain/repositories/habit_repository.dart';
import '../datasources/habit_remote_data_source.dart';

@LazySingleton(as: HabitRepository)
class HabitRepositoryImpl implements HabitRepository {
  final HabitRemoteDataSource _remoteDataSource;

  final _createdController = StreamController<Habit>.broadcast();
  final _updatedController = StreamController<Habit>.broadcast();
  final _deletedController = StreamController<String>.broadcast();
  final _entryController = StreamController<HabitEntryResult>.broadcast();
  final _prayerController = StreamController<PrayerEntryResult>.broadcast();

  HabitRepositoryImpl(this._remoteDataSource);

  @override
  Stream<Habit> get onHabitCreated => _createdController.stream;

  @override
  Stream<Habit> get onHabitUpdated => _updatedController.stream;

  @override
  Stream<String> get onHabitDeleted => _deletedController.stream;

  @override
  Stream<HabitEntryResult> get onHabitEntryChanged => _entryController.stream;

  @override
  Stream<PrayerEntryResult> get onPrayerDoneChanged => _prayerController.stream;

  @override
  Future<HabitDay> getHabits({
    HabitStatus status = HabitStatus.active,
    DateTime? from,
    DateTime? to,
  }) {
    return _remoteDataSource.getHabits(status: status, from: from, to: to);
  }

  @override
  Future<PrayerEntryResult> setPrayerDone({
    required String prayerKey,
    required DateTime date,
    required bool done,
  }) async {
    final entry = await _remoteDataSource.setPrayerDone(
      prayerKey: prayerKey,
      date: date,
      done: done,
    );
    _prayerController.add(entry);
    return entry;
  }

  @override
  Future<Habit> createHabit(Habit draft) async {
    final habit = await _remoteDataSource.createHabit(draft);
    _createdController.add(habit);
    return habit;
  }

  @override
  Future<Habit> updateHabit(Habit habit) async {
    final updated = await _remoteDataSource.updateHabit(habit);
    _updatedController.add(updated);
    return updated;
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
  Future<void> deleteHabit(String habitId) async {
    await _remoteDataSource.deleteHabit(habitId);
    _deletedController.add(habitId);
  }
}
