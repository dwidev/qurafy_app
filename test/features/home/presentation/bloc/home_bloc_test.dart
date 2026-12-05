import 'package:qurafy_app/core/utils/reading_duration.dart';

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_updated_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_changed_event.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_my_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_changed_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit_day.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/prayer_entry_result.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/get_habits_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/set_prayer_done_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/set_habit_entry_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/watch_habit_created_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/watch_habit_entry_changed_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/watch_habit_updated_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/watch_prayer_done_changed_use_case.dart';
import 'package:qurafy_app/features/habit_tracker/domain/usecases/watch_habit_deleted_use_case.dart';
import 'package:qurafy_app/features/journey/domain/entities/calendar_month.dart';
import 'package:qurafy_app/features/journey/domain/usecases/get_calendar_use_cases.dart';
import 'package:qurafy_app/features/quran/domain/usecases/sync_daily_verse_widget_use_case.dart';

class MockGetActiveKhatamPlanUseCase extends Mock
    implements GetActiveKhatamPlanUseCase {}

class MockWatchScheduleCompletedUseCase extends Mock
    implements WatchScheduleCompletedUseCase {}

class MockWatchPlanCancelledUseCase extends Mock
    implements WatchPlanCancelledUseCase {}

class MockWatchPlanUpdatedUseCase extends Mock
    implements WatchPlanUpdatedUseCase {}

class MockWatchSessionCreatedUseCase extends Mock
    implements WatchSessionCreatedUseCase {}

class MockGetMyGroupUseCase extends Mock implements GetMyGroupUseCase {}

class MockWatchGroupChangedUseCase extends Mock
    implements WatchGroupChangedUseCase {}

class MockGetHabitsUseCase extends Mock implements GetHabitsUseCase {}

class MockSetPrayerDoneUseCase extends Mock implements SetPrayerDoneUseCase {}

class MockSetHabitEntryUseCase extends Mock implements SetHabitEntryUseCase {}

class MockSyncHabitRemindersUseCase extends Mock
    implements SyncHabitRemindersUseCase {}

class MockWatchHabitCreatedUseCase extends Mock
    implements WatchHabitCreatedUseCase {}

class MockWatchHabitEntryChangedUseCase extends Mock
    implements WatchHabitEntryChangedUseCase {}

class MockWatchPrayerDoneChangedUseCase extends Mock
    implements WatchPrayerDoneChangedUseCase {}

class MockWatchHabitUpdatedUseCase extends Mock
    implements WatchHabitUpdatedUseCase {}

class MockWatchHabitDeletedUseCase extends Mock
    implements WatchHabitDeletedUseCase {}

class MockGetCalendarMonthUseCase extends Mock
    implements GetCalendarMonthUseCase {}

class MockGetCalendarDayUseCase extends Mock implements GetCalendarDayUseCase {}

class MockSyncDailyVerseWidgetUseCase extends Mock
    implements SyncDailyVerseWidgetUseCase {}

void main() {
  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const GetHabitsParams());
    registerFallbackValue(
      SyncHabitRemindersParams(
        habits: const [],
        now: DateTime(2026, 11, 6),
        language: 'id',
      ),
    );
    registerFallbackValue(const GetCalendarMonthParams());
    registerFallbackValue(const GetCalendarDayParams(''));
  });

  late MockGetActiveKhatamPlanUseCase mockGetActivePlan;
  late MockWatchScheduleCompletedUseCase mockWatchScheduleCompleted;
  late MockWatchPlanCancelledUseCase mockWatchPlanCancelled;
  late MockWatchPlanUpdatedUseCase mockWatchPlanUpdated;
  late MockWatchSessionCreatedUseCase mockWatchSessionCreated;
  late MockGetMyGroupUseCase mockGetMyGroup;
  late MockWatchGroupChangedUseCase mockWatchGroupChanged;
  late MockGetHabitsUseCase mockGetHabits;
  late MockSetPrayerDoneUseCase mockSetPrayerDone;
  late MockSetHabitEntryUseCase mockSetHabitEntry;
  late MockWatchHabitCreatedUseCase mockWatchHabitCreated;
  late MockWatchHabitEntryChangedUseCase mockWatchHabitEntryChanged;
  late MockWatchPrayerDoneChangedUseCase mockWatchPrayerDoneChanged;
  late MockWatchHabitUpdatedUseCase mockWatchHabitUpdated;
  late MockWatchHabitDeletedUseCase mockWatchHabitDeleted;
  late MockSyncHabitRemindersUseCase mockSyncHabitReminders;
  late MockGetCalendarMonthUseCase mockGetCalendarMonth;
  late MockGetCalendarDayUseCase mockGetCalendarDay;
  late MockSyncDailyVerseWidgetUseCase mockSyncDailyVerse;

  late StreamController<CompleteScheduleResult> scheduleStreamController;
  late StreamController<String> planCancelledStreamController;
  late StreamController<KhatamPlan> planUpdatedStreamController;
  late StreamController<ReadingSession> sessionCreatedStreamController;
  late StreamController<GroupChangedEvent> groupChangedStreamController;
  late Completer<Either<Failure, KhatamGroup?>> deferredGroup;
  late HomeBloc homeBloc;

  setUp(() {
    deferredGroup = Completer<Either<Failure, KhatamGroup?>>();
    mockGetActivePlan = MockGetActiveKhatamPlanUseCase();
    mockWatchScheduleCompleted = MockWatchScheduleCompletedUseCase();
    mockWatchPlanCancelled = MockWatchPlanCancelledUseCase();
    mockWatchPlanUpdated = MockWatchPlanUpdatedUseCase();
    mockWatchSessionCreated = MockWatchSessionCreatedUseCase();
    mockGetMyGroup = MockGetMyGroupUseCase();
    mockWatchGroupChanged = MockWatchGroupChangedUseCase();
    mockGetHabits = MockGetHabitsUseCase();
    mockSetPrayerDone = MockSetPrayerDoneUseCase();
    mockSetHabitEntry = MockSetHabitEntryUseCase();
    mockWatchHabitCreated = MockWatchHabitCreatedUseCase();
    mockWatchHabitEntryChanged = MockWatchHabitEntryChangedUseCase();
    mockWatchPrayerDoneChanged = MockWatchPrayerDoneChangedUseCase();
    mockWatchHabitUpdated = MockWatchHabitUpdatedUseCase();
    mockWatchHabitDeleted = MockWatchHabitDeletedUseCase();
    mockSyncHabitReminders = MockSyncHabitRemindersUseCase();
    mockGetCalendarMonth = MockGetCalendarMonthUseCase();
    mockGetCalendarDay = MockGetCalendarDayUseCase();
    mockSyncDailyVerse = MockSyncDailyVerseWidgetUseCase();
    when(() => mockSyncDailyVerse(any()))
        .thenAnswer((_) async => const Right(null));

    scheduleStreamController =
        StreamController<CompleteScheduleResult>.broadcast();
    planCancelledStreamController = StreamController<String>.broadcast();
    planUpdatedStreamController = StreamController<KhatamPlan>.broadcast();
    sessionCreatedStreamController =
        StreamController<ReadingSession>.broadcast();
    groupChangedStreamController =
        StreamController<GroupChangedEvent>.broadcast();

    when(() => mockWatchScheduleCompleted())
        .thenAnswer((_) => scheduleStreamController.stream);
    when(() => mockWatchPlanCancelled())
        .thenAnswer((_) => planCancelledStreamController.stream);
    when(() => mockWatchPlanUpdated())
        .thenAnswer((_) => planUpdatedStreamController.stream);
    when(() => mockWatchSessionCreated())
        .thenAnswer((_) => sessionCreatedStreamController.stream);
    when(() => mockWatchGroupChanged())
        .thenAnswer((_) => groupChangedStreamController.stream);
    when(() => mockWatchHabitCreated()).thenAnswer((_) => const Stream.empty());
    when(() => mockWatchHabitEntryChanged())
        .thenAnswer((_) => const Stream.empty());
    when(() => mockWatchPrayerDoneChanged())
        .thenAnswer((_) => const Stream.empty());
    when(() => mockWatchHabitUpdated()).thenAnswer((_) => const Stream.empty());
    when(() => mockWatchHabitDeleted()).thenAnswer((_) => const Stream.empty());
    when(() => mockSyncHabitReminders(any()))
        .thenAnswer((_) async => const Right(null));

    when(() => mockGetMyGroup(any()))
        .thenAnswer((_) async => const Right(null));
    when(() => mockGetHabits(any())).thenAnswer(
      (_) async =>
          const Right(HabitDay(prayers: PrayerChecklist.empty, habits: [])),
    );
    when(() => mockGetCalendarMonth(any())).thenAnswer(
      (_) async => Right(
        CalendarMonth(
          from: DateTime(2026, 10, 1),
          to: DateTime(2026, 10, 31),
          timezone: 'Asia/Jakarta',
          days: const [],
        ),
      ),
    );
    when(() => mockGetCalendarDay(any())).thenAnswer(
      (_) async => Right(
        CalendarDay(
          date: DateTime(2026, 10, 12),
          timezone: 'Asia/Jakarta',
          schedules: const [],
          total: 0,
          completed: 0,
          remaining: 0,
          missed: 0,
          groupMemberCount: 0,
          groupDailyTargetPages: 0,
          plans: const [],
          habits: const [],
          totals: CalendarTotals.zero,
        ),
      ),
    );

    homeBloc = HomeBloc(
      mockGetActivePlan,
      mockWatchScheduleCompleted,
      mockWatchPlanCancelled,
      mockWatchPlanUpdated,
      mockWatchSessionCreated,
      mockGetMyGroup,
      mockWatchGroupChanged,
      mockGetHabits,
      mockSetPrayerDone,
      mockSetHabitEntry,
      mockWatchHabitCreated,
      mockWatchHabitEntryChanged,
      mockWatchPrayerDoneChanged,
      mockWatchHabitUpdated,
      mockWatchHabitDeleted,
      mockSyncHabitReminders,
      mockGetCalendarMonth,
      mockGetCalendarDay,
      mockSyncDailyVerse,
    );
  });

  tearDown(() {
    homeBloc.close();
    scheduleStreamController.close();
    planCancelledStreamController.close();
    planUpdatedStreamController.close();
    sessionCreatedStreamController.close();
    groupChangedStreamController.close();
  });

  final testGroup = KhatamGroup(
    id: 'grp-1',
    name: 'Khatam Keluarga',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime(2026, 10, 6),
    memberCount: 6,
    collectiveProgressPercent: 42,
  );

  final testPlan = KhatamPlan(
    id: 'plan-1',
    userId: 'user-1',
    name: 'Khatam Ramadhan',
    startPosition: const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    startDate: DateTime(2026, 9, 6),
    targetDate: DateTime(2026, 10, 6),
    status: 'active',
  );

  final testSchedule = KhatamSchedule(
    id: 'sch-1',
    planId: 'plan-1',
    dayNumber: 1,
    scheduledDate: DateTime(2026, 9, 6),
    startPosition: const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    endPosition: const Position(
      page: 20,
      surah: 2,
      verse: 141,
      juz: 1,
      surahNameId: 'Al-Baqarah',
      surahNameArabic: 'البقرة',
    ),
    status: 'today',
  );

  final refreshedSchedule = testSchedule.copyWith(
    status: 'completed',
    sessionSummary: () => const SessionSummary(
      sessionCount: 1,
      totalDuration: ReadingDuration.zero,
      lastReadPosition: Position(
        page: 20,
        surah: 2,
        verse: 141,
        juz: 1,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
      ),
    ),
  );

  const testProgress = KhatamProgress(
    dayNumber: 1,
    totalDays: 30,
    percentCompleted: 3,
    daysRemaining: 29,
    streak: 1,
    exactDaysDone: 1,
  );

  group('HomeBloc', () {
    test('initial state is HomeInitial', () {
      expect(homeBloc.state, const HomeInitial());
    });

    blocTest<HomeBloc, HomeState>(
      'emits plan dulu sebagai HomeLoaded(group masih memuat) saat plan ada',
      build: () {
        when(() => mockGetActivePlan(false)).thenAnswer(
          (_) async => Right((
            plan: testPlan,
            currentSchedule: testSchedule,
            progress: null,
          )),
        );
        final groupCompleter = Completer<Either<Failure, KhatamGroup?>>();
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) => groupCompleter.future);

        addTearDown(() {
          if (!groupCompleter.isCompleted) {
            groupCompleter.complete(const Right(null));
          }
        });
        return homeBloc;
      },
      act: (bloc) async {
        bloc.add(const LoadHomeDataEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          isPlanLoading: false,
          isGroupLoading: true,
        ),
      ],
      wait: const Duration(milliseconds: 50),
    );

    blocTest<HomeBloc, HomeState>(
      'akhirnya memuat penuh saat plan & grup keduanya selesai',
      build: () {
        when(() => mockGetActivePlan(false)).thenAnswer(
          (_) async => Right((
            plan: testPlan,
            currentSchedule: testSchedule,
            progress: null,
          )),
        );
        // Grup tetap lambat: plan selesai lebih dulu, jadi kartu plan tampil
        // duluan sambil kerangka grup menyusul — keduanya paralel.
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) => deferredGroup.future);
        addTearDown(() {
          if (!deferredGroup.isCompleted) {
            deferredGroup.complete(const Right(null));
          }
        });
        return homeBloc;
      },
      act: (bloc) async {
        bloc.add(const LoadHomeDataEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        deferredGroup.complete(const Right(null));
      },
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          isPlanLoading: false,
          isGroupLoading: true,
        ),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          isPlanLoading: false,
          isGroupLoading: false,
        ),
      ],
      wait: const Duration(milliseconds: 50),
    );

    blocTest<HomeBloc, HomeState>(
      'plan & grup dua-duanya kosong → HomeEmpty',
      build: () {
        when(() => mockGetActivePlan(false))
            .thenAnswer((_) async => const Right(null));
        // Grup dijawab kosong seketika (lihat setUp): plan & grup sama-sama
        // kosong, jadi empty state memang pantas muncul.
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent(language: 'id')),
      // Paralel: plan kosong selesai lebih dulu → `HomeLoaded` tanpa plan
      // dengan kerangka grup, baru `HomeEmpty` setelah grup terjawab kosong.
      expect: () => [
        const HomeLoading(),
        const HomeLoaded(isPlanLoading: false, isGroupLoading: true),
        const HomeEmpty(),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'plan kosong & grup lambat: plan section tampil paralel, bukan menunggu grup',
      build: () {
        when(() => mockGetActivePlan(false))
            .thenAnswer((_) async => const Right(null));
        // Konsep paralel: plan kosong selesai lebih dulu, grup belum. Yang
        // keluar adalah `HomeLoaded` tanpa plan + kerangka grup — bukan
        // ditahan. `HomeEmpty` baru muncul setelah grup terjawab kosong.
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) => deferredGroup.future);

        addTearDown(() {
          if (!deferredGroup.isCompleted) {
            deferredGroup.complete(const Right(null));
          }
        });
        return homeBloc;
      },
      act: (bloc) async {
        bloc.add(const LoadHomeDataEvent(language: 'id'));
        // Biarkan future plan selesai lebih dulu, sementara grup belum.
        await Future<void>.delayed(Duration.zero);
        deferredGroup.complete(const Right(null));
      },
      expect: () => [
        const HomeLoading(),
        const HomeLoaded(isPlanLoading: false, isGroupLoading: true),
        const HomeEmpty(),
      ],
      wait: const Duration(milliseconds: 50),
    );

    blocTest<HomeBloc, HomeState>(
      'plan kosong tapi grup ADA & grup lambat: kartu grup tetap muncul, tanpa empty state',
      build: () {
        when(() => mockGetActivePlan(false))
            .thenAnswer((_) async => const Right(null));
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) => deferredGroup.future);

        addTearDown(() {
          if (!deferredGroup.isCompleted) {
            deferredGroup.complete(Right(testGroup));
          }
        });
        return homeBloc;
      },
      act: (bloc) async {
        bloc.add(const LoadHomeDataEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        deferredGroup.complete(Right(testGroup));
      },
      expect: () => [
        const HomeLoading(),
        const HomeLoaded(isPlanLoading: false, isGroupLoading: true),
        HomeLoaded(group: testGroup, isPlanLoading: false),
      ],
      wait: const Duration(milliseconds: 50),
    );

    blocTest<HomeBloc, HomeState>(
      'kegagalan plan muncul sebagai error kartu, bukan HomeError penuh',
      build: () {
        when(() => mockGetActivePlan(true)).thenAnswer(
          (_) async => const Left(ServerFailure(message: 'Network Error')),
        );
        return homeBloc;
      },
      act: (bloc) =>
          bloc.add(const LoadHomeDataEvent(forceRefresh: true, language: 'id')),
      expect: () => [
        const HomeLoading(),
        const HomeLoaded(
          isPlanLoading: false,
          isGroupLoading: true,
          planError: 'Network Error',
        ),
        const HomeLoaded(planError: 'Network Error'),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'reacts to WatchScheduleCompletedUseCase stream and updates schedule state',
      seed: () => HomeLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        progress: null,
      ),
      build: () {
        when(() => mockGetActivePlan(true)).thenAnswer(
          (_) async => Right((
            plan: testPlan,
            currentSchedule: refreshedSchedule,
            progress: testProgress,
          )),
        );
        return homeBloc;
      },
      act: (bloc) {
        scheduleStreamController.add(
          const CompleteScheduleResult(
            scheduleId: 'sch-1',
            status: 'completed',
            isPlanCompleted: false,
            progress: testProgress,
          ),
        );
      },
      expect: () => [
        // Selesai membaca hanya menyegarkan plan (bukan grup), jadi kerangka
        // plan ditandai "sedang dimuat" dulu sambil membawa data lama.
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          isPlanLoading: true,
          isGroupLoading: false,
        ),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: refreshedSchedule,
          progress: testProgress,
          isPlanLoading: false,
          isGroupLoading: false,
        ),
      ],
      verify: (bloc) {
        // Selesai membaca tidak boleh memanggil `groups/me` (getMyGroup).
        verifyNever(() => mockGetMyGroup(any()));
      },
    );

    blocTest<HomeBloc, HomeState>(
      'reacts to WatchPlanCancelledUseCase stream and emits HomeEmpty',
      seed: () => HomeLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        progress: null,
      ),
      build: () => homeBloc,
      act: (bloc) {
        planCancelledStreamController.add('plan-1');
      },
      expect: () => [const HomeEmpty()],
    );

    blocTest<HomeBloc, HomeState>(
      'load awal membawa data grup sungguhan',
      build: () {
        when(() => mockGetActivePlan(false)).thenAnswer(
          (_) async => Right((
            plan: testPlan,
            currentSchedule: testSchedule,
            progress: null,
          )),
        );
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) async => Right(testGroup));
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent(language: 'id')),
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          isPlanLoading: false,
          isGroupLoading: true,
        ),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          group: testGroup,
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'kegagalan grup tidak menjatuhkan dashboard — error tampil di kartu',
      build: () {
        when(() => mockGetActivePlan(false)).thenAnswer(
          (_) async => Right((
            plan: testPlan,
            currentSchedule: testSchedule,
            progress: null,
          )),
        );
        when(() => mockGetMyGroup(any())).thenAnswer(
          (_) async => const Left(ServerFailure(message: 'Group Error')),
        );
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent(language: 'id')),
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          isPlanLoading: false,
          isGroupLoading: true,
        ),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          group: null,
          groupError: 'Group Error',
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'kabar perubahan grup menyegarkan grup TANPA mengubah plan/jadwal',
      seed: () => HomeLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        progress: testProgress,
      ),
      build: () {
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) async => Right(testGroup));
        return homeBloc;
      },
      act: (bloc) {
        groupChangedStreamController.add(
          const GroupChangedEvent(
            kind: GroupChangeKind.progressChanged,
            groupId: 'grp-1',
            collectiveProgressPercent: 55,
          ),
        );
      },
      expect: () => [
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: testProgress,
          group: testGroup,
        ),
      ],
      verify: (bloc) {
        final state = bloc.state as HomeLoaded;
        expect(state.plan, testPlan);
        expect(state.currentSchedule, testSchedule);
        expect(state.progress, testProgress);
      },
    );

    blocTest<HomeBloc, HomeState>(
      'kabar keluar grup mengosongkan grup di kartu',
      seed: () => HomeLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        progress: null,
        group: testGroup,
      ),
      build: () {
        when(() => mockGetMyGroup(any()))
            .thenAnswer((_) async => const Right(null));
        return homeBloc;
      },
      act: (bloc) {
        groupChangedStreamController.add(
          const GroupChangedEvent(kind: GroupChangeKind.left, groupId: 'grp-1'),
        );
      },
      expect: () => [
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          group: null,
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'kabar gabung grup memakai grup dari event TANPA memanggil groups/me',
      seed: () => HomeLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        progress: testProgress,
      ),
      build: () => homeBloc,
      act: (bloc) {
        groupChangedStreamController.add(
          GroupChangedEvent(
            kind: GroupChangeKind.joined,
            groupId: testGroup.id,
            group: testGroup,
          ),
        );
      },
      expect: () => [
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: testProgress,
          group: testGroup,
        ),
      ],
      verify: (bloc) {
        // Gabung sudah membawa grup lengkap dari server — tak boleh fetch ulang.
        verifyNever(() => mockGetMyGroup(any()));
      },
    );

    blocTest<HomeBloc, HomeState>(
      'checklist sholat dari layar Habit langsung memperbarui kartu Home',
      seed: () => HomeLoaded(
        habits: const [
          Habit(
            id: 'subuh',
            title: 'Subuh',
            iconKey: 'sunrise',
            category: HabitCategory.prayer,
            isPrayer: true,
          ),
        ],
      ),
      build: () => homeBloc,
      act: (bloc) => bloc.add(
        const PrayerDoneChangedHomeEvent(
          PrayerEntryResult(
            date: '2026-11-18',
            prayerKey: 'subuh',
            done: true,
            doneCount: 1,
            total: 5,
          ),
        ),
      ),
      expect: () => [
        const HomeLoaded(
          habits: [
            Habit(
              id: 'subuh',
              title: 'Subuh',
              iconKey: 'sunrise',
              category: HabitCategory.prayer,
              isPrayer: true,
              doneToday: true,
              completedDates: {'2026-11-18'},
            ),
          ],
        ),
      ],
    );
  });
}
