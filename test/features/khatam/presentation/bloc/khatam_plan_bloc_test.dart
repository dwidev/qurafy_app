import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/cancel_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/create_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_overview_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/regenerate_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_updated_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';

class MockGetPlanOverviewUseCase extends Mock
    implements GetPlanOverviewUseCase {}

class MockCreateKhatamPlanUseCase extends Mock
    implements CreateKhatamPlanUseCase {}

class MockRegeneratePlanUseCase extends Mock implements RegeneratePlanUseCase {}

class MockCancelPlanUseCase extends Mock implements CancelPlanUseCase {}

class MockWatchScheduleCompletedUseCase extends Mock
    implements WatchScheduleCompletedUseCase {}

class MockWatchPlanCancelledUseCase extends Mock
    implements WatchPlanCancelledUseCase {}

class MockWatchPlanUpdatedUseCase extends Mock
    implements WatchPlanUpdatedUseCase {}

class MockWatchSessionCreatedUseCase extends Mock
    implements WatchSessionCreatedUseCase {}

void main() {
  late MockGetPlanOverviewUseCase mockGetPlanOverview;
  late MockCreateKhatamPlanUseCase mockCreatePlan;
  late MockRegeneratePlanUseCase mockRegeneratePlan;
  late MockCancelPlanUseCase mockCancelPlan;
  late MockWatchScheduleCompletedUseCase mockWatchScheduleCompleted;
  late MockWatchPlanCancelledUseCase mockWatchPlanCancelled;
  late MockWatchPlanUpdatedUseCase mockWatchPlanUpdated;
  late MockWatchSessionCreatedUseCase mockWatchSessionCreated;

  late StreamController<CompleteScheduleResult> scheduleStreamController;
  late StreamController<String> planCancelledStreamController;
  late StreamController<KhatamPlan> planUpdatedStreamController;
  late StreamController<ReadingSession> sessionCreatedStreamController;
  late KhatamPlanBloc khatamPlanBloc;

  final testPlan = KhatamPlan(
    id: 'plan-1',
    userId: 'user-1',
    name: 'Ramadhan Challenge',
    startPosition: const ReadingPosition(page: 1),
    startDate: DateTime(2026, 9, 6),
    targetDate: DateTime(2026, 10, 6),
    status: 'active',
  );

  final testSchedule = KhatamSchedule(
    id: 'sch-1',
    planId: 'plan-1',
    dayNumber: 1,
    scheduledDate: DateTime(2026, 9, 6),
    startPosition: const ReadingPosition(page: 1),
    endPosition: const ReadingPosition(page: 20),
    status: 'today',
  );

  final testOverview = KhatamOverview(
    plan: testPlan,
    todaySchedule: testSchedule,
    schedules: [testSchedule],
    totalDays: 30,
    completedDays: 0,
    missedDays: 0,
    remainingDays: 30,
    currentDay: 1,
    totalPages: 604,
    readPages: 0,
    progressPercentage: 0,
    status: 'active',
    streakDays: 0,
  );

  setUp(() {
    mockGetPlanOverview = MockGetPlanOverviewUseCase();
    mockCreatePlan = MockCreateKhatamPlanUseCase();
    mockRegeneratePlan = MockRegeneratePlanUseCase();
    mockCancelPlan = MockCancelPlanUseCase();
    mockWatchScheduleCompleted = MockWatchScheduleCompletedUseCase();
    mockWatchPlanCancelled = MockWatchPlanCancelledUseCase();
    mockWatchPlanUpdated = MockWatchPlanUpdatedUseCase();
    mockWatchSessionCreated = MockWatchSessionCreatedUseCase();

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

    khatamPlanBloc = KhatamPlanBloc(
      mockGetPlanOverview,
      mockCreatePlan,
      mockRegeneratePlan,
      mockCancelPlan,
      mockWatchScheduleCompleted,
      mockWatchPlanCancelled,
      mockWatchPlanUpdated,
      mockWatchSessionCreated,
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
        when(() => mockGetPlanOverview('plan-1'))
            .thenAnswer((_) async => Right(testOverview));
        return khatamPlanBloc;
      },
      act: (bloc) {
        planUpdatedStreamController.add(testPlan);
      },
      expect: () => [
        const KhatamPlanLoading(),
        KhatamPlanLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          overview: testOverview,
        ),
      ],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'reacts to WatchPlanCancelledUseCase stream and emits KhatamPlanEmpty',
      seed: () => KhatamPlanLoaded(
        plan: testPlan,
        currentSchedule: testSchedule,
        overview: testOverview,
      ),
      build: () => khatamPlanBloc,
      act: (bloc) {
        planCancelledStreamController.add('plan-1');
      },
      expect: () => [const KhatamPlanEmpty()],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'onCreateNewPlan loads overview and emits KhatamPlanLoaded with overview',
      build: () {
        when(
          () => mockCreatePlan(
            const CreatePlanParams(
              name: 'Ramadhan Challenge',
              startDate: '2026-09-06',
              targetDate: '2026-10-06',
              startPosition: ReadingPosition(page: 1),
            ),
          ),
        ).thenAnswer(
          (_) async => Right((plan: testPlan, schedules: [testSchedule])),
        );
        when(() => mockGetPlanOverview('plan-1'))
            .thenAnswer((_) async => Right(testOverview));
        return khatamPlanBloc;
      },
      act: (bloc) {
        bloc.add(
          const CreateNewKhatamPlanEvent(
            CreatePlanParams(
              name: 'Ramadhan Challenge',
              startDate: '2026-09-06',
              targetDate: '2026-10-06',
              startPosition: ReadingPosition(page: 1),
            ),
          ),
        );
      },
      expect: () => [
        const KhatamPlanLoading(),
        KhatamPlanLoaded(
          plan: testPlan,
          currentSchedule: testSchedule,
          overview: testOverview,
        ),
      ],
    );
  });
}
