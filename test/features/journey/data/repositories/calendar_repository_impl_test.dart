import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_entry_result.dart';
import 'package:qurafy_app/features/habit_tracker/domain/repositories/habit_repository.dart';
import 'package:qurafy_app/features/journey/data/datasources/calendar_remote_data_source.dart';
import 'package:qurafy_app/features/journey/data/models/calendar_month_model.dart';
import 'package:qurafy_app/features/journey/data/models/calendar_week_model.dart';
import 'package:qurafy_app/features/journey/data/repositories/calendar_repository_impl.dart';

class MockCalendarRemoteDataSource extends Mock
    implements CalendarRemoteDataSource {}

class MockHabitRepository extends Mock implements HabitRepository {}

void main() {
  late MockCalendarRemoteDataSource remote;
  late MockHabitRepository habits;
  late StreamController<HabitEntryResult> entryChanges;
  late QurafyInMemoryCacheManager cache;
  late CalendarRepositoryImpl repository;

  CalendarMonthModel month(String key) => CalendarMonthModel(
    from: DateTime.parse('$key-01'),
    to: DateTime.parse('$key-28'),
    timezone: 'Asia/Jakarta',
    days: const [],
  );

  setUp(() {
    remote = MockCalendarRemoteDataSource();
    habits = MockHabitRepository();
    entryChanges = StreamController<HabitEntryResult>.broadcast();
    cache = QurafyInMemoryCacheManager();
    when(() => habits.onHabitEntryChanged)
        .thenAnswer((_) => entryChanges.stream);
    repository = CalendarRepositoryImpl(remote, cache, habits);
  });

  tearDown(() => entryChanges.close());

  test('panggilan berulang dengan parameter sama memakai cache', () async {
    when(() => remote.getMonth(month: '2026-11'))
        .thenAnswer((_) async => month('2026-11'));

    await repository.getMonth(month: '2026-11');
    await repository.getMonth(month: '2026-11');

    verify(() => remote.getMonth(month: '2026-11')).called(1);
  });

  test('parameter berbeda memakai entry cache berbeda', () async {
    when(() => remote.getMonth(month: '2026-11'))
        .thenAnswer((_) async => month('2026-11'));
    when(() => remote.getMonth(month: '2026-12'))
        .thenAnswer((_) async => month('2026-12'));

    await repository.getMonth(month: '2026-11');
    await repository.getMonth(month: '2026-12');

    verify(() => remote.getMonth(month: '2026-11')).called(1);
    verify(() => remote.getMonth(month: '2026-12')).called(1);
  });

  test('perubahan entry habit membuang cache kalender', () async {
    when(() => remote.getMonth(month: '2026-11'))
        .thenAnswer((_) async => month('2026-11'));

    await repository.getMonth(month: '2026-11');
    entryChanges.add(
      const HabitEntryResult(
        id: 'habit-1',
        date: '2026-11-21',
        value: 1,
        done: true,
        streak: 3,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await repository.getMonth(month: '2026-11');

    verify(() => remote.getMonth(month: '2026-11')).called(2);
  });

  test('invalidasi kalender tidak membuang cache domain lain', () async {
    when(() => remote.getMonth(month: '2026-11'))
        .thenAnswer((_) async => month('2026-11'));
    cache.put('prayer:schedule:2026-11-21', 'schedule');

    await repository.getMonth(month: '2026-11');
    entryChanges.add(
      const HabitEntryResult(
        id: 'habit-1',
        date: '2026-11-21',
        value: 1,
        done: true,
        streak: 3,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cache.get<String>('prayer:schedule:2026-11-21'), 'schedule');
  });

  test('jadwal mingguan dan harian juga memakai cache', () async {
    when(() => remote.getWeek(date: '2026-11-21')).thenAnswer(
      (_) async => CalendarWeekModel(
        weekStart: DateTime(2026, 11, 21),
        weekEnd: DateTime(2026, 11, 27),
        timezone: 'Asia/Jakarta',
        days: const [],
      ),
    );

    await repository.getWeek(date: '2026-11-21');
    await repository.getWeek(date: '2026-11-21');

    verify(() => remote.getWeek(date: '2026-11-21')).called(1);
  });
}
