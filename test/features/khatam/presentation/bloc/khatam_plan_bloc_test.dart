import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/features/khatam/data/models/plan_created_notification_model.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedules_pagination.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/services/khatam_notification_center.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/cancel_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/create_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_overview_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_schedules_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/pause_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/regenerate_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/resume_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_updated_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';

class MockGetPlanOverviewUseCase extends Mock
    implements GetPlanOverviewUseCase {}

class MockGetPlanSchedulesUseCase extends Mock
    implements GetPlanSchedulesUseCase {}

class MockCreateKhatamPlanUseCase extends Mock
    implements CreateKhatamPlanUseCase {}

class MockRegeneratePlanUseCase extends Mock implements RegeneratePlanUseCase {}

class MockPausePlanUseCase extends Mock implements PausePlanUseCase {}

class MockResumePlanUseCase extends Mock implements ResumePlanUseCase {}

class MockCancelPlanUseCase extends Mock implements CancelPlanUseCase {}

class MockWatchScheduleCompletedUseCase extends Mock
    implements WatchScheduleCompletedUseCase {}

class MockWatchPlanCancelledUseCase extends Mock
    implements WatchPlanCancelledUseCase {}

class MockWatchPlanUpdatedUseCase extends Mock
    implements WatchPlanUpdatedUseCase {}

class MockWatchSessionCreatedUseCase extends Mock
    implements WatchSessionCreatedUseCase {}

class MockSystemNotificationPresenter extends Mock
    implements SystemNotificationPresenter {}

class MockKhatamNotificationCenter extends Mock
    implements KhatamNotificationCenter {}

void main() {
  late KhatamPlanBloc khatamPlanBloc;
  late MockGetPlanOverviewUseCase mockGetPlanOverview;
  late MockGetPlanSchedulesUseCase mockGetPlanSchedules;
  late MockCreateKhatamPlanUseCase mockCreatePlan;
  late MockRegeneratePlanUseCase mockRegeneratePlan;
  late MockPausePlanUseCase mockPausePlan;
  late MockResumePlanUseCase mockResumePlan;
  late MockCancelPlanUseCase mockCancelPlan;
  late MockWatchScheduleCompletedUseCase mockWatchScheduleCompleted;
  late MockWatchPlanCancelledUseCase mockWatchPlanCancelled;
  late MockWatchPlanUpdatedUseCase mockWatchPlanUpdated;
  late MockWatchSessionCreatedUseCase mockWatchSessionCreated;
  late MockSystemNotificationPresenter mockNotificationPresenter;
  late MockKhatamNotificationCenter mockNotificationCenter;

  late StreamController<CompleteScheduleResult> scheduleStreamController;
  late StreamController<String> planCancelledStreamController;
  late StreamController<KhatamPlan> planUpdatedStreamController;
  late StreamController<ReadingSession> sessionCreatedStreamController;

  final plan = KhatamPlan(
    id: 'p-1',
    userId: 'u-1',
    name: 'Ramadhan Plan',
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

  final schedule1 = KhatamSchedule(
    id: 's-1',
    planId: 'p-1',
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

  final overview = KhatamOverview(
    plan: plan,
    todaySchedule: schedule1,
    schedules: [schedule1],
    consistency: const [],
    totalDays: 30,
    completedDays: 0,
    missedDays: 0,
    remainingDays: 30,
    currentDay: 1,
    totalPages: 604,
    readPages: 0,
    progressPercentage: 0.0,
    status: 'active',
    streakDays: 0,
  );

  final pagination = KhatamSchedulesPagination(
    schedules: [schedule1],
    page: 1,
    limit: 10,
    totalItems: 1,
    totalPages: 1,
    hasNextPage: false,
  );

  final firstPlanNotification = PlanCreatedNotificationModel(
    notificationId: 'n-1',
    category: NotificationCategory.pencapaian,
    kind: 'first_plan',
    title: '🌱 Langkah pertamamu dimulai',
    body:
        'Rencana khatammu sudah siap. Hari ini halaman pertama perjalananmu — '
        'jalani dengan tenang, sedikit demi sedikit, dan nikmati setiap bagiannya.',
  );

  setUpAll(() {
    registerFallbackValue(
      const CreatePlanParams(
        name: 'Test',
        startDate: '2026-09-06',
        targetDate: '2026-10-06',
        startPosition: ReadingPosition(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
      ),
    );
    registerFallbackValue(const GetPlanSchedulesParams(planId: 'p-1'));
    registerFallbackValue(
      const RegeneratePlanParams(
        planId: '',
        targetDate: '2026-10-06',
        operation: 'target_change',
      ),
    );
    registerFallbackValue('');
    registerFallbackValue(
      PausePlanParams(planId: 'p-1', endDate: DateTime(2026, 9, 20)),
    );
  });

  setUp(() {
    mockGetPlanOverview = MockGetPlanOverviewUseCase();
    mockGetPlanSchedules = MockGetPlanSchedulesUseCase();
    mockCreatePlan = MockCreateKhatamPlanUseCase();
    mockRegeneratePlan = MockRegeneratePlanUseCase();
    mockPausePlan = MockPausePlanUseCase();
    mockResumePlan = MockResumePlanUseCase();
    mockCancelPlan = MockCancelPlanUseCase();
    mockWatchScheduleCompleted = MockWatchScheduleCompletedUseCase();
    mockWatchPlanCancelled = MockWatchPlanCancelledUseCase();
    mockWatchPlanUpdated = MockWatchPlanUpdatedUseCase();
    mockWatchSessionCreated = MockWatchSessionCreatedUseCase();
    mockNotificationPresenter = MockSystemNotificationPresenter();
    mockNotificationCenter = MockKhatamNotificationCenter();

    scheduleStreamController =
        StreamController<CompleteScheduleResult>.broadcast();
    planCancelledStreamController = StreamController<String>.broadcast();
    planUpdatedStreamController = StreamController<KhatamPlan>.broadcast();
    sessionCreatedStreamController =
        StreamController<ReadingSession>.broadcast();

    when(() => mockWatchScheduleCompleted())
        .thenAnswer((_) => scheduleStreamController.stream);
    when(() => mockWatchPlanCancelled())
        .thenAnswer((_) => planCancelledStreamController.stream);
    when(() => mockWatchPlanUpdated())
        .thenAnswer((_) => planUpdatedStreamController.stream);
    when(() => mockWatchSessionCreated())
        .thenAnswer((_) => sessionCreatedStreamController.stream);
    when(() => mockGetPlanSchedules(any()))
        .thenAnswer((_) async => Right(pagination));
    when(
      () => mockNotificationPresenter.show(
        title: any(named: 'title'),
        body: any(named: 'body'),
        category: any(named: 'category'),
        notificationId: any(named: 'notificationId'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockNotificationCenter.planPaused(
        projectedTargetDate: any(named: 'projectedTargetDate'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockNotificationCenter.planResumed(
        newTargetDate: any(named: 'newTargetDate'),
        shiftDays: any(named: 'shiftDays'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockNotificationCenter.smartRecoveryApplied(
        newTargetDate: any(named: 'newTargetDate'),
      ),
    ).thenAnswer((_) async {});

    khatamPlanBloc = KhatamPlanBloc(
      mockGetPlanOverview,
      mockGetPlanSchedules,
      mockCreatePlan,
      mockRegeneratePlan,
      mockPausePlan,
      mockResumePlan,
      mockCancelPlan,
      mockWatchScheduleCompleted,
      mockWatchPlanCancelled,
      mockWatchPlanUpdated,
      mockWatchSessionCreated,
      mockNotificationPresenter,
      mockNotificationCenter,
    );
  });

  tearDown(() {
    khatamPlanBloc.close();
    scheduleStreamController.close();
    planCancelledStreamController.close();
    planUpdatedStreamController.close();
    sessionCreatedStreamController.close();
  });

  group('KhatamPlanBloc Reactivity', () {
    test('initial state is KhatamPlanInitial', () {
      expect(khatamPlanBloc.state, const KhatamPlanInitial());
    });

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'reacts to WatchPlanUpdatedUseCase stream and reloads active plan overview',
      build: () {
        when(() => mockGetPlanOverview('p-1'))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) {
        planUpdatedStreamController.add(plan);
      },
      expect: () => [
        const KhatamPlanLoading(),
        KhatamPlanLoaded(
          plan: plan,
          currentSchedule: schedule1,
          overview: overview,
          paginatedSchedules: [schedule1],
          activeFilter: 'all',
          currentPage: 1,
          hasNextPage: false,
        ),
      ],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'reacts to WatchPlanCancelledUseCase stream and emits KhatamPlanEmpty',
      build: () => khatamPlanBloc,
      act: (bloc) {
        planCancelledStreamController.add('p-1');
      },
      expect: () => [const KhatamPlanEmpty()],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'onCreateNewPlan loads overview and emits KhatamPlanLoaded with overview',
      build: () {
        when(() => mockCreatePlan(any())).thenAnswer(
          (_) async => Right((
            plan: plan,
            schedules: [schedule1],
            firstPlanNotification: null,
          )),
        );
        when(() => mockGetPlanOverview('p-1'))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) {
        bloc.add(
          CreateNewKhatamPlanEvent(
            CreatePlanParams(
              name: 'Ramadhan Plan',
              startDate: '2026-09-06',
              targetDate: '2026-10-06',
              startPosition: const ReadingPosition(
                page: 1,
                surah: 1,
                verse: 1,
                juz: 1,
                surahNameId: 'Al-Fatihah',
                surahNameArabic: 'الفاتحة',
              ),
            ),
          ),
        );
        // Di aplikasi, repository memancarkan plan baru lewat `onPlanUpdated`
        // setelah create berhasil; itulah yang memuat overview dan memunculkan
        // `KhatamPlanLoaded`.
        planUpdatedStreamController.add(plan);
      },
      expect: () => [
        const KhatamPlanLoading(),
        KhatamPlanLoaded(
          plan: plan,
          currentSchedule: schedule1,
          overview: overview,
          paginatedSchedules: [schedule1],
        ),
      ],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'onCreateNewPlan shows a local notification when the first-plan notification is present',
      build: () {
        when(() => mockCreatePlan(any())).thenAnswer(
          (_) async => Right((
            plan: plan,
            schedules: [schedule1],
            firstPlanNotification: firstPlanNotification,
          )),
        );
        when(() => mockGetPlanOverview('p-1'))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(
        CreateNewKhatamPlanEvent(
          CreatePlanParams(
            name: 'Ramadhan Plan',
            startDate: '2026-09-06',
            targetDate: '2026-10-06',
            startPosition: const ReadingPosition(
              page: 1,
              surah: 1,
              verse: 1,
              juz: 1,
              surahNameId: 'Al-Fatihah',
              surahNameArabic: 'الفاتحة',
            ),
          ),
        ),
      ),
      verify: (_) {
        verify(
          () => mockNotificationPresenter.show(
            title: firstPlanNotification.title,
            body: firstPlanNotification.body,
            category: firstPlanNotification.category,
            notificationId: firstPlanNotification.notificationId,
          ),
        ).called(1);
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'onCreateNewPlan shows no local notification when the first-plan notification is absent',
      build: () {
        when(() => mockCreatePlan(any())).thenAnswer(
          (_) async => Right((
            plan: plan,
            schedules: [schedule1],
            firstPlanNotification: null,
          )),
        );
        when(() => mockGetPlanOverview('p-1'))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(
        CreateNewKhatamPlanEvent(
          CreatePlanParams(
            name: 'Ramadhan Plan',
            startDate: '2026-09-06',
            targetDate: '2026-10-06',
            startPosition: const ReadingPosition(
              page: 1,
              surah: 1,
              verse: 1,
              juz: 1,
              surahNameId: 'Al-Fatihah',
              surahNameArabic: 'الفاتحة',
            ),
          ),
        ),
      ),
      verify: (_) {
        verifyNever(
          () => mockNotificationPresenter.show(
            title: any(named: 'title'),
            body: any(named: 'body'),
            category: any(named: 'category'),
            notificationId: any(named: 'notificationId'),
          ),
        );
      },
    );
  });

  group('KhatamPlanBloc Regenerate Plan (Smart Recovery)', () {
    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'sends operation=smart_recovery and surfaces a generic error on failure',
      build: () {
        when(() => mockRegeneratePlan(any())).thenAnswer(
          (_) async => Left(
            ServerFailure(message: 'Server error', code: 'SERVER_ERROR'),
          ),
        );
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(
        RegenerateKhatamPlanEvent(
          planId: 'p-1',
          targetDate: '2026-10-09',
          operation: RegenerateOperation.smartRecovery,
        ),
      ),
      expect: () => [
        const KhatamPlanLoading(),
        isA<KhatamPlanError>().having(
          (s) => s.message,
          'message',
          'Server error',
        ),
      ],
      verify: (_) {
        final captured = verify(() => mockRegeneratePlan(captureAny()))
            .captured;
        final params = captured.single as RegeneratePlanParams;
        expect(params.planId, 'p-1');
        expect(params.targetDate, '2026-10-09');
        expect(params.operation, 'smart_recovery');
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'has no quota gate: smart recovery never surfaces a Pro/upgrade message',
      build: () {
        when(() => mockRegeneratePlan(any())).thenAnswer(
          (_) async => Left(
            ServerFailure(message: 'Server error', code: 'SERVER_ERROR'),
          ),
        );
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(
        RegenerateKhatamPlanEvent(
          planId: 'p-1',
          targetDate: '2026-10-09',
          operation: RegenerateOperation.smartRecovery,
        ),
      ),
      expect: () => [
        const KhatamPlanLoading(),
        predicate<KhatamPlanError>(
          (state) =>
              !state.message.toLowerCase().contains('pro') &&
              !state.message.toLowerCase().contains('upgrade') &&
              !state.message.toLowerCase().contains('langganan'),
        ),
      ],
    );
  });

  group('KhatamPlanBloc Regenerate Plan (Target Change)', () {
    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'emits KhatamPlanError with generic message on other failure',
      build: () {
        when(() => mockRegeneratePlan(any())).thenAnswer(
          (_) async => Left(
            ServerFailure(message: 'Server error', code: 'SERVER_ERROR'),
          ),
        );
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(
        RegenerateKhatamPlanEvent(
          planId: 'p-1',
          targetDate: '2026-10-09',
          operation: RegenerateOperation.targetChange,
        ),
      ),
      expect: () => [
        const KhatamPlanLoading(),
        isA<KhatamPlanError>().having(
          (s) => s.message,
          'message',
          'Server error',
        ),
      ],
    );
  });

  group('KhatamPlanBloc Pause Plan quota errors (§3.13)', () {
    // Seed: dorong ke state Loaded lewat stream plan-updated (pola sama dengan
    // tes reactivity), lalu kirim event pause yang gagal dari server.
    void seedLoadedPlan() {
      when(() => mockGetPlanOverview('p-1'))
          .thenAnswer((_) async => Right(overview));
    }

    Future<void> assertPauseError({
      required String code,
      required Matcher messageMatcher,
    }) async {
      when(() => mockPausePlan(any())).thenAnswer(
        (_) async => Left(ServerFailure(message: 'raw server', code: code)),
      );
      seedLoadedPlan();

      // 1. Tunggu sampai plan termuat (state Loaded) — pause hanya diproses dari
      //    state ini.
      final loaded = khatamPlanBloc.stream.firstWhere(
        (state) => state is KhatamPlanLoaded,
      );
      planUpdatedStreamController.add(plan);
      await loaded;

      // 2. Kirim pause, lalu tangkap state Loaded yang membawa actionError.
      final errored = khatamPlanBloc.stream.firstWhere(
        (state) => state is KhatamPlanLoaded && state.actionError != null,
      );
      khatamPlanBloc.add(
        PauseKhatamPlanEvent(planId: 'p-1', endDate: DateTime(2026, 9, 20)),
      );
      final state = await errored;
      final message = (state as KhatamPlanLoaded).actionError!;

      expect(message, messageMatcher);
      // Nada manusiawi: tanpa kata yang menghakimi atau menakut-nakuti.
      final lower = message.toLowerCase();
      for (final banned in ['gagal', 'dilarang', 'tidak diizinkan', 'error']) {
        expect(lower.contains(banned), isFalse, reason: 'mengandung "$banned"');
      }
    }

    test(
      'PAUSE_DURATION_EXCEEDED → pesan tentang batas panjang jeda',
      () async {
        await assertPauseError(
          code: 'PAUSE_DURATION_EXCEEDED',
          messageMatcher: allOf(
            contains('batas maksimalnya'),
            contains('lebih dekat'),
          ),
        );
      },
    );

    test('PAUSE_COUNT_EXCEEDED → pesan menenangkan kuota jeda', () async {
      await assertPauseError(
        code: 'PAUSE_COUNT_EXCEEDED',
        messageMatcher: allOf(contains('Kuota jeda'), contains('aman')),
      );
    });

    test(
      'PAUSE_TOTAL_SHIFT_EXCEEDED → pesan menawarkan Smart Recovery',
      () async {
        await assertPauseError(
          code: 'PAUSE_TOTAL_SHIFT_EXCEEDED',
          messageMatcher: allOf(contains('target'), contains('Smart Recovery')),
        );
      },
    );

    test('kode tak dikenal → pesan server diteruskan apa adanya', () async {
      when(() => mockPausePlan(any())).thenAnswer(
        (_) async =>
            Left(ServerFailure(message: 'raw server', code: 'SOMETHING_ELSE')),
      );
      seedLoadedPlan();

      final loaded = khatamPlanBloc.stream.firstWhere(
        (state) => state is KhatamPlanLoaded,
      );
      planUpdatedStreamController.add(plan);
      await loaded;

      final errored = khatamPlanBloc.stream.firstWhere(
        (state) => state is KhatamPlanLoaded && state.actionError != null,
      );
      khatamPlanBloc.add(
        PauseKhatamPlanEvent(planId: 'p-1', endDate: DateTime(2026, 9, 20)),
      );
      final state = await errored;

      expect((state as KhatamPlanLoaded).actionError, 'raw server');
    });
  });
}
