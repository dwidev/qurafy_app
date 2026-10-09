import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_state.dart';
import 'package:qurafy_app/features/home/presentation/pages/home_page.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_updated_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_session_created_use_case.dart';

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

void main() {
  late MockGetActiveKhatamPlanUseCase getActivePlan;
  late MockWatchScheduleCompletedUseCase watchScheduleCompleted;
  late MockWatchPlanCancelledUseCase watchPlanCancelled;
  late MockWatchPlanUpdatedUseCase watchPlanUpdated;
  late MockWatchSessionCreatedUseCase watchSessionCreated;

  late StreamController<CompleteScheduleResult> scheduleCompletedController;
  late StreamController<String> planCancelledController;
  late StreamController<KhatamPlan> planUpdatedController;
  late StreamController<ReadingSession> sessionCreatedController;

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    getActivePlan = MockGetActiveKhatamPlanUseCase();
    watchScheduleCompleted = MockWatchScheduleCompletedUseCase();
    watchPlanCancelled = MockWatchPlanCancelledUseCase();
    watchPlanUpdated = MockWatchPlanUpdatedUseCase();
    watchSessionCreated = MockWatchSessionCreatedUseCase();

    scheduleCompletedController =
        StreamController<CompleteScheduleResult>.broadcast();
    planCancelledController = StreamController<String>.broadcast();
    planUpdatedController = StreamController<KhatamPlan>.broadcast();
    sessionCreatedController = StreamController<ReadingSession>.broadcast();

    when(() => watchScheduleCompleted())
        .thenAnswer((_) => scheduleCompletedController.stream);
    when(() => watchPlanCancelled())
        .thenAnswer((_) => planCancelledController.stream);
    when(() => watchPlanUpdated())
        .thenAnswer((_) => planUpdatedController.stream);
    when(() => watchSessionCreated())
        .thenAnswer((_) => sessionCreatedController.stream);
  });

  tearDown(() async {
    await scheduleCompletedController.close();
    await planCancelledController.close();
    await planUpdatedController.close();
    await sessionCreatedController.close();
  });

  HomeBloc buildBloc() => HomeBloc(
    getActivePlan,
    watchScheduleCompleted,
    watchPlanCancelled,
    watchPlanUpdated,
    watchSessionCreated,
  );

  testWidgets(
    'HomeBlocScope hanya membuat bloc & memuat data sekali walau dipicu rebuild',
    (tester) async {
      when(() => getActivePlan(any())).thenAnswer(
        (_) async => const Right<Failure, ({
          KhatamPlan plan,
          KhatamSchedule? currentSchedule,
          KhatamProgress? progress,
        })?>(null),
      );

      var buildCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: StatefulBuilder(
            builder: (context, setState) {
              buildCount++;
              return HomeBlocScope(
                blocFactory: buildBloc,
                // `BlocBuilder` membaca bloc → memicu `create` sekali (provider
                // malas); rebuild berikutnya tak boleh memicunya lagi.
                child: BlocBuilder<HomeBloc, HomeState>(
                  builder: (context, state) => TextButton(
                    onPressed: () => setState(() {}),
                    child: const Text('rebuild'),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Paksa beberapa kali pembangunan ulang pohon di atas provider.
      await tester.tap(find.text('rebuild'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('rebuild'));
      await tester.pumpAndSettle();

      expect(buildCount, greaterThan(1));
      // Inti perbaikan: rebuild tak memicu permintaan `plans/active` baru —
      // total tetap satu sejak provider dipasang.
      verify(() => getActivePlan(any())).called(1);
    },
  );
}
