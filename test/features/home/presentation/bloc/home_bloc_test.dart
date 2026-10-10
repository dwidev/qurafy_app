import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_event.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_state.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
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

void main() {
  // `GetMyGroupUseCase` dipanggil dengan `NoParams`; mocktail butuh contoh
  // fallback agar matcher `any()` bisa dipakai pada tipe itu.
  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  late MockGetActiveKhatamPlanUseCase mockGetActivePlan;
  late MockWatchScheduleCompletedUseCase mockWatchScheduleCompleted;
  late MockWatchPlanCancelledUseCase mockWatchPlanCancelled;
  late MockWatchPlanUpdatedUseCase mockWatchPlanUpdated;
  late MockWatchSessionCreatedUseCase mockWatchSessionCreated;
  late MockGetMyGroupUseCase mockGetMyGroup;
  late MockWatchGroupChangedUseCase mockWatchGroupChanged;

  late StreamController<CompleteScheduleResult> scheduleStreamController;
  late StreamController<String> planCancelledStreamController;
  late StreamController<KhatamPlan> planUpdatedStreamController;
  late StreamController<ReadingSession> sessionCreatedStreamController;
  late StreamController<GroupChangedEvent> groupChangedStreamController;
  late HomeBloc homeBloc;

  setUp(() {
    mockGetActivePlan = MockGetActiveKhatamPlanUseCase();
    mockWatchScheduleCompleted = MockWatchScheduleCompletedUseCase();
    mockWatchPlanCancelled = MockWatchPlanCancelledUseCase();
    mockWatchPlanUpdated = MockWatchPlanUpdatedUseCase();
    mockWatchSessionCreated = MockWatchSessionCreatedUseCase();
    mockGetMyGroup = MockGetMyGroupUseCase();
    mockWatchGroupChanged = MockWatchGroupChangedUseCase();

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

    // Bawaan: belum ikut grup. Test yang peduli grup akan menimpanya.
    when(() => mockGetMyGroup(any()))
        .thenAnswer((_) async => const Right(null));

    homeBloc = HomeBloc(
      mockGetActivePlan,
      mockWatchScheduleCompleted,
      mockWatchPlanCancelled,
      mockWatchPlanUpdated,
      mockWatchSessionCreated,
      mockGetMyGroup,
      mockWatchGroupChanged,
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
    startPosition: const ReadingPosition(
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
    startPosition: const ReadingPosition(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    endPosition: const ReadingPosition(
      page: 20,
      surah: 2,
      verse: 141,
      juz: 1,
      surahNameId: 'Al-Baqarah',
      surahNameArabic: 'البقرة',
    ),
    status: 'today',
  );

  // Jadwal sesudah sesi ditutup, seperti yang dilaporkan backend: statusnya
  // berubah dan ringkasan sesinya terisi.
  final refreshedSchedule = testSchedule.copyWith(
    status: 'completed',
    sessionSummary: () => const SessionSummary(
      sessionCount: 1,
      totalDurationSeconds: 0,
      lastReadPosition: ReadingPosition(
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
      'emits [HomeLoading, HomeLoaded] when active plan exists',
      build: () {
        when(() => mockGetActivePlan(false)).thenAnswer(
          (_) async => Right((
            plan: testPlan,
            currentSchedule: testSchedule,
            progress: null,
          )),
        );
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent()),
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'emits [HomeLoading, HomeEmpty] when no active plan exists',
      build: () {
        when(() => mockGetActivePlan(false))
            .thenAnswer((_) async => const Right(null));
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent()),
      expect: () => [const HomeLoading(), const HomeEmpty()],
    );

    blocTest<HomeBloc, HomeState>(
      'emits [HomeLoading, HomeError] when failure occurs',
      build: () {
        when(() => mockGetActivePlan(true)).thenAnswer(
          (_) async => const Left(ServerFailure(message: 'Network Error')),
        );
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent(forceRefresh: true)),
      expect: () => [const HomeLoading(), const HomeError('Network Error')],
    );

    blocTest<HomeBloc, HomeState>(
      'reacts to WatchScheduleCompletedUseCase stream and updates schedule state',
      seed: () => HomeLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        progress: null,
      ),
      build: () {
        // Jadwal yang selesai tidak dihitung ulang di sisi Flutter: bloc memuat
        // ulang data dengan `forceRefresh`, jadi backend yang menentukan bentuk
        // akhirnya. Stub di bawah mewakili jawaban itu.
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
        HomeLoaded(
          plan: testPlan,
          currentSchedule: refreshedSchedule,
          progress: testProgress,
        ),
      ],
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

    // ── Grup Khatam Bareng ────────────────────────────────────────────────────
    // Kartu di dashboard memakai data sungguhan dari use case milik Home sendiri
    // (bukan provider grup milik halaman Khatam Group), dan ikut mutakhir saat
    // menerima kabar perubahan grup.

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
      act: (bloc) => bloc.add(const LoadHomeDataEvent()),
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          group: testGroup,
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'gagal membaca grup tidak menjatuhkan dashboard — grup jadi null',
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
      act: (bloc) => bloc.add(const LoadHomeDataEvent()),
      expect: () => [
        const HomeLoading(),
        HomeLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          progress: null,
          group: null,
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
        // Plan, jadwal, dan progres harus identik dengan seed — hanya grup yang
        // berubah, supaya kartu lain tidak berkedip.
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
  });
}
