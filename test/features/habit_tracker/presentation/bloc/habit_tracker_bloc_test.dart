import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_day.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_reminder.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/prayer_entry_result.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/get_habits_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/create_habit_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/set_habit_entry_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/set_prayer_done_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/set_habit_pinned_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/update_habit_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/delete_habit_use_case.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/get_cached_prayer_schedule_use_case.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/get_prayer_schedule_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/bloc/habit_tracker_bloc.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/bloc/habit_tracker_event.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/bloc/habit_tracker_state.dart';

class MockGetHabitsUseCase extends Mock implements GetHabitsUseCase {}

class MockSetPrayerDoneUseCase extends Mock implements SetPrayerDoneUseCase {}

class MockCreateHabitUseCase extends Mock implements CreateHabitUseCase {}

class MockUpdateHabitUseCase extends Mock implements UpdateHabitUseCase {}

class MockSetHabitEntryUseCase extends Mock implements SetHabitEntryUseCase {}

class MockSetHabitPinnedUseCase extends Mock implements SetHabitPinnedUseCase {}

class MockSyncHabitRemindersUseCase extends Mock
    implements SyncHabitRemindersUseCase {}

class MockDeleteHabitUseCase extends Mock implements DeleteHabitUseCase {}

class MockGetPrayerScheduleUseCase extends Mock
    implements GetPrayerScheduleUseCase {}

class MockGetCachedPrayerScheduleUseCase extends Mock
    implements GetCachedPrayerScheduleUseCase {}

void main() {
  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const GetHabitsParams());
    registerFallbackValue(
      SetPrayerDoneParams(
        prayerKey: 'subuh',
        date: DateTime(2026, 11, 6),
        done: true,
      ),
    );
    registerFallbackValue(
      const CreateHabitParams(
        Habit(id: 'draft', title: 'Dzikir', iconKey: 'heart'),
      ),
    );
    registerFallbackValue(
      SyncHabitRemindersParams(
        habits: const [],
        now: DateTime(2026, 11, 6),
        language: 'id',
      ),
    );
    registerFallbackValue(
      const UpdateHabitParams(
        Habit(id: 'habit-1', title: 'Dzikir', iconKey: 'heart'),
      ),
    );
  });

  late MockGetHabitsUseCase mockGetHabits;
  late MockSetPrayerDoneUseCase mockSetPrayerDone;
  late MockCreateHabitUseCase mockCreateHabit;
  late MockUpdateHabitUseCase mockUpdateHabit;
  late MockSetHabitEntryUseCase mockSetHabitEntry;
  late MockGetPrayerScheduleUseCase mockGetPrayerSchedule;
  late MockGetCachedPrayerScheduleUseCase mockGetCachedPrayerSchedule;
  late MockSetHabitPinnedUseCase mockSetHabitPinned;
  late MockSyncHabitRemindersUseCase mockSyncHabitReminders;
  late MockDeleteHabitUseCase mockDeleteHabit;
  late Completer<Either<Failure, PrayerSchedule>> scheduleCompleter;

  final subuh = Habit(
    id: 'subuh',
    title: 'Subuh',
    iconKey: 'sunrise',
    category: HabitCategory.prayer,
    isPrayer: true,
    doneToday: false,
  );

  final day = HabitDay(
    prayers: PrayerChecklist(
      date: '2026-11-06',
      total: 5,
      doneCount: 0,
      items: [subuh],
    ),
    habits: const [],
  );

  setUp(() {
    mockGetHabits = MockGetHabitsUseCase();
    mockSetPrayerDone = MockSetPrayerDoneUseCase();
    mockCreateHabit = MockCreateHabitUseCase();
    mockUpdateHabit = MockUpdateHabitUseCase();
    mockSetHabitEntry = MockSetHabitEntryUseCase();
    mockGetPrayerSchedule = MockGetPrayerScheduleUseCase();
    mockGetCachedPrayerSchedule = MockGetCachedPrayerScheduleUseCase();
    when(() => mockGetCachedPrayerSchedule()).thenReturn(null);
    mockSetHabitPinned = MockSetHabitPinnedUseCase();
    mockSyncHabitReminders = MockSyncHabitRemindersUseCase();
    mockDeleteHabit = MockDeleteHabitUseCase();
    when(() => mockSyncHabitReminders(any()))
        .thenAnswer((_) async => const Right(null));
    when(() => mockGetPrayerSchedule(any())).thenAnswer(
      (_) async => const Left(ServerFailure(message: 'no schedule')),
    );
    when(() => mockGetHabits(any())).thenAnswer((_) async => Right(day));
  });

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'habit baru dari server langsung masuk daftar',
    build: () {
      when(() => mockCreateHabit(any())).thenAnswer(
        (_) async =>
            const Right(Habit(id: 'new-1', title: 'Dzikir', iconKey: 'heart')),
      );
      return HabitTrackerBloc(
        mockGetHabits,
        mockSetPrayerDone,
        mockCreateHabit,
        mockUpdateHabit,
        mockSetHabitEntry,
        mockSetHabitPinned,
        mockSyncHabitReminders,
        mockDeleteHabit,
        mockGetPrayerSchedule,
        mockGetCachedPrayerSchedule,
      );
    },
    act: (bloc) async {
      bloc.add(const LoadHabitsEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        const CreateHabitEvent(
          Habit(id: 'draft', title: 'Dzikir', iconKey: 'heart'),
        ),
      );
    },
    skip: 2,
    expect: () => [
      isA<HabitTrackerLoaded>().having(
        (s) => s.data.habits.single.id,
        'new habit id',
        'new-1',
      ),
    ],
  );

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'gagal membuat habit menyimpan pesan error tanpa mengganti data',
    build: () {
      when(() => mockCreateHabit(any())).thenAnswer(
        (_) async => const Left(ServerFailure(message: 'Server sedang sibuk')),
      );
      return HabitTrackerBloc(
        mockGetHabits,
        mockSetPrayerDone,
        mockCreateHabit,
        mockUpdateHabit,
        mockSetHabitEntry,
        mockSetHabitPinned,
        mockSyncHabitReminders,
        mockDeleteHabit,
        mockGetPrayerSchedule,
        mockGetCachedPrayerSchedule,
      );
    },
    act: (bloc) async {
      bloc.add(const LoadHabitsEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        const CreateHabitEvent(
          Habit(id: 'draft', title: 'Dzikir', iconKey: 'heart'),
        ),
      );
    },
    skip: 2,
    expect: () => [
      isA<HabitTrackerLoaded>()
          .having((s) => s.errorMessage, 'errorMessage', 'Server sedang sibuk')
          .having((s) => s.data.prayers.total, 'data sholat tetap', 5),
    ],
  );

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'toggle sholat memperbarui state setelah server mengonfirmasi',
    build: () {
      when(() => mockSetPrayerDone(any())).thenAnswer(
        (_) async => const Right(
          PrayerEntryResult(
            date: '2026-11-06',
            prayerKey: 'subuh',
            done: true,
            doneCount: 1,
            total: 5,
          ),
        ),
      );
      return HabitTrackerBloc(
        mockGetHabits,
        mockSetPrayerDone,
        mockCreateHabit,
        mockUpdateHabit,
        mockSetHabitEntry,
        mockSetHabitPinned,
        mockSyncHabitReminders,
        mockDeleteHabit,
        mockGetPrayerSchedule,
        mockGetCachedPrayerSchedule,
      );
    },
    act: (bloc) async {
      bloc.add(const LoadHabitsEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        TogglePrayerEvent(
          prayerKey: 'subuh',
          date: DateTime(2026, 11, 6),
          done: true,
        ),
      );
    },
    skip: 2,
    expect: () => [
      isA<HabitTrackerLoaded>().having(
        (s) => s.data.prayers.doneCount,
        'doneCount',
        1,
      ),
    ],
  );

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'ubah habit memakai hasil server sebagai sumber pengingat',
    build: () {
      when(() => mockGetHabits(any())).thenAnswer(
        (_) async => Right(
          HabitDay(
            prayers: PrayerChecklist.empty,
            habits: const [
              Habit(id: 'habit-1', title: 'Dzikir', iconKey: 'heart'),
            ],
          ),
        ),
      );
      when(() => mockUpdateHabit(any())).thenAnswer(
        (_) async => const Right(
          Habit(
            id: 'habit-1',
            title: 'Dzikir baru',
            iconKey: 'heart',
            reminder: HabitReminder(
              enabled: true,
              time: HabitReminderTime(hour: 6, minute: 30),
            ),
          ),
        ),
      );
      return HabitTrackerBloc(
        mockGetHabits,
        mockSetPrayerDone,
        mockCreateHabit,
        mockUpdateHabit,
        mockSetHabitEntry,
        mockSetHabitPinned,
        mockSyncHabitReminders,
        mockDeleteHabit,
        mockGetPrayerSchedule,
        mockGetCachedPrayerSchedule,
      );
    },
    act: (bloc) async {
      bloc.add(const LoadHabitsEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        const UpdateHabitEvent(
          Habit(
            id: 'habit-1',
            title: 'Dzikir baru',
            iconKey: 'heart',
            reminder: HabitReminder(
              enabled: true,
              time: HabitReminderTime(hour: 6, minute: 30),
            ),
          ),
        ),
      );
    },
    skip: 2,
    expect: () => [
      isA<HabitTrackerLoaded>()
          .having((s) => s.data.habits.single.title, 'title', 'Dzikir baru')
          .having(
            (s) => s.data.habits.single.reminder?.enabled,
            'reminder enabled',
            isTrue,
          )
          .having(
            (s) => s.data.habits.single.reminder?.time.label,
            'reminder time',
            '06:30',
          ),
    ],
  );

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'jadwal dari cache langsung dipakai tanpa menghitung ulang',
    build: () {
      when(() => mockGetCachedPrayerSchedule()).thenReturn(
        PrayerSchedule(
          locationName: 'Bandung, ID',
          subuh: DateTime(2026, 11, 6, 4, 30),
          terbit: DateTime(2026, 11, 6, 5, 45),
          dzuhur: DateTime(2026, 11, 6, 11, 50),
          ashar: DateTime(2026, 11, 6, 15, 10),
          maghrib: DateTime(2026, 11, 6, 17, 55),
          isya: DateTime(2026, 11, 6, 19, 5),
          nextPrayer: PrayerType.subuh,
          nextPrayerName: 'Subuh',
          nextPrayerTime: DateTime(2026, 11, 6, 4, 30),
          timeRemainingToNext: Duration.zero,
        ),
      );
      return HabitTrackerBloc(
        mockGetHabits,
        mockSetPrayerDone,
        mockCreateHabit,
        mockUpdateHabit,
        mockSetHabitEntry,
        mockSetHabitPinned,
        mockSyncHabitReminders,
        mockDeleteHabit,
        mockGetPrayerSchedule,
        mockGetCachedPrayerSchedule,
      );
    },
    act: (bloc) => bloc.add(const LoadHabitsEvent(language: 'id')),
    expect: () => [
      const HabitTrackerLoading(),
      isA<HabitTrackerLoaded>().having(
        (s) => s.data.prayers.items.single.scheduledAt,
        'jam subuh dari cache',
        DateTime(2026, 11, 6, 4, 30),
      ),
    ],
    verify: (_) => verifyNever(() => mockGetPrayerSchedule(any())),
  );

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'jam sholat menyusul tanpa menahan tampilnya habit',
    build: () {
      scheduleCompleter = Completer<Either<Failure, PrayerSchedule>>();
      when(() => mockGetPrayerSchedule(any()))
          .thenAnswer((_) => scheduleCompleter.future);
      return HabitTrackerBloc(
        mockGetHabits,
        mockSetPrayerDone,
        mockCreateHabit,
        mockUpdateHabit,
        mockSetHabitEntry,
        mockSetHabitPinned,
        mockSyncHabitReminders,
        mockDeleteHabit,
        mockGetPrayerSchedule,
        mockGetCachedPrayerSchedule,
      );
    },
    act: (bloc) async {
      bloc.add(const LoadHabitsEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      scheduleCompleter.complete(
        Right(
          PrayerSchedule(
            locationName: 'Bandung, ID',
            subuh: DateTime(2026, 11, 6, 4, 30),
            terbit: DateTime(2026, 11, 6, 5, 45),
            dzuhur: DateTime(2026, 11, 6, 11, 50),
            ashar: DateTime(2026, 11, 6, 15, 10),
            maghrib: DateTime(2026, 11, 6, 17, 55),
            isya: DateTime(2026, 11, 6, 19, 5),
            nextPrayer: PrayerType.subuh,
            nextPrayerName: 'Subuh',
            nextPrayerTime: DateTime(2026, 11, 6, 4, 30),
            timeRemainingToNext: Duration.zero,
          ),
        ),
      );
    },
    wait: const Duration(milliseconds: 20),
    expect: () => [
      const HabitTrackerLoading(),
      isA<HabitTrackerLoaded>().having(
        (s) => s.data.prayers.items.single.scheduledAt,
        'jam belum ada saat jadwal masih dihitung',
        isNull,
      ),
      isA<HabitTrackerLoaded>().having(
        (s) => s.data.prayers.items.single.scheduledAt,
        'jam subuh terisi dari jadwal',
        DateTime(2026, 11, 6, 4, 30),
      ),
    ],
  );

  blocTest<HabitTrackerBloc, HabitTrackerState>(
    'sync pengingat memakai bahasa dari event',
    build: () => HabitTrackerBloc(
      mockGetHabits,
      mockSetPrayerDone,
      mockCreateHabit,
      mockUpdateHabit,
      mockSetHabitEntry,
      mockSetHabitPinned,
      mockSyncHabitReminders,
      mockDeleteHabit,
      mockGetPrayerSchedule,
      mockGetCachedPrayerSchedule,
    ),
    act: (bloc) => bloc.add(const LoadHabitsEvent(language: 'en')),
    wait: const Duration(milliseconds: 20),
    verify: (_) {
      final params =
          verify(() => mockSyncHabitReminders(captureAny())).captured.single
              as SyncHabitRemindersParams;
      expect(params.language, 'en');
    },
  );
}
