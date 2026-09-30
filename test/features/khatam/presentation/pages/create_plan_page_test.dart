import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedules_pagination.dart';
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
import 'package:qurafy_app/features/khatam/presentation/pages/create_plan_page.dart';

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

void main() {
  final sl = GetIt.instance;

  setUpAll(() {
    registerFallbackValue(const GetPlanSchedulesParams(planId: 'plan-1'));
  });

  setUp(() async {
    await sl.reset();

    final getOverview = MockGetPlanOverviewUseCase();
    final getSchedules = MockGetPlanSchedulesUseCase();
    final createPlan = MockCreateKhatamPlanUseCase();
    final regenerate = MockRegeneratePlanUseCase();
    final pausePlan = MockPausePlanUseCase();
    final resumePlan = MockResumePlanUseCase();
    final cancelPlan = MockCancelPlanUseCase();
    final watchSchedule = MockWatchScheduleCompletedUseCase();
    final watchPlanCancelled = MockWatchPlanCancelledUseCase();
    final watchPlanUpdated = MockWatchPlanUpdatedUseCase();
    final watchSessionCreated = MockWatchSessionCreatedUseCase();

    when(() => watchSchedule()).thenAnswer((_) => const Stream.empty());
    when(() => watchPlanCancelled()).thenAnswer((_) => const Stream.empty());
    when(() => watchPlanUpdated()).thenAnswer((_) => const Stream.empty());
    when(() => watchSessionCreated()).thenAnswer((_) => const Stream.empty());
    when(
      () => getSchedules(any()),
    ).thenAnswer((_) async => const Right(KhatamSchedulesPagination.empty()));

    sl.registerFactory<KhatamPlanBloc>(
      () => KhatamPlanBloc(
        getOverview,
        getSchedules,
        createPlan,
        regenerate,
        pausePlan,
        resumePlan,
        cancelPlan,
        watchSchedule,
        watchPlanCancelled,
        watchPlanUpdated,
        watchSessionCreated,
        MockSystemNotificationPresenter(),
      ),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets(
    'renders CreatePlanPage with inputs and save button in form body',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: CreatePlanPage(khatamPlanBloc: sl<KhatamPlanBloc>()),
        ),
      );

      expect(find.text('Target Khatam Baru'), findsOneWidget);
      expect(find.text('NAMA PLAN'), findsOneWidget);
      expect(find.text('TANGGAL MULAI'), findsOneWidget);
      expect(find.text('MULAI DARI'), findsOneWidget);
      expect(find.text('TARGET WAKTU'), findsOneWidget);

      final saveButtonFinder = find.text('Simpan');
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(saveButtonFinder, findsOneWidget);
    },
  );
}
