import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedules_pagination.dart';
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
import 'package:qurafy_app/features/khatam/presentation/pages/create_plan_page.dart';
import 'package:qurafy_app/features/khatam/presentation/utils/plan_formatters.dart';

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
        MockKhatamNotificationCenter(),
      ),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets(
    'renders CreatePlanPage with inputs and save button in form body',
    (tester) async {
      await _pumpCreatePlan(tester);

      expect(find.text('Target Khatam Baru'), findsOneWidget);
      expect(find.text('NAMA PLAN'), findsOneWidget);
      expect(find.text('TANGGAL MULAI'), findsOneWidget);
      expect(find.text('TITIK MULAI'), findsOneWidget);
      expect(find.text('JADWAL'), findsOneWidget);
      // Kartu ringkasan (pola Statistik) tampil sebelum tombol Simpan.
      expect(find.text('RINGKASAN'), findsOneWidget);
      expect(find.text('RENCANA KHATAM'), findsOneWidget);

      final saveButtonFinder = find.text('Simpan');
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(saveButtonFinder, findsOneWidget);
    },
  );

  testWidgets('nama bawaan mengikuti bulan berjalan dalam bahasa Indonesia', (
    tester,
  ) async {
    await _pumpCreatePlan(tester);

    // Nama muncul dua kali: di kartu ringkasan dan di dalam TextField.
    final expected = 'Target Khatam ${indoMonthName(DateTime.now().month)}';
    expect(find.text(expected), findsWidgets);
    expect(find.text('Ramadan Challenge'), findsNothing);
  });

  testWidgets('tombol Simpan nonaktif saat nama plan dikosongkan', (
    tester,
  ) async {
    await _pumpCreatePlan(tester);

    final list = find.byType(ListView).first;

    // Field nama ada di atas; tombol Simpan di bawah. Keduanya dicapai dengan
    // menggulir, dan ListView membuang anak yang jauh dari viewport.
    await tester.enterText(find.byType(TextField).first, '   ');
    await tester.pump();

    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();

    final saveButton = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Simpan'),
        matching: find.byType(ElevatedButton),
      ),
    );

    expect(saveButton.onPressed, isNull);
  });

  testWidgets(
    'kartu ringkasan menampilkan nama plan secara live saat diketik',
    (tester) async {
      await _pumpCreatePlan(tester);

      // Nama bawaan mengikuti bulan berjalan.
      final defaultName =
          'Target Khatam ${indoMonthName(DateTime.now().month)}';
      expect(find.text(defaultName), findsWidgets);

      await tester.enterText(find.byType(TextField).first, 'Khatam Kilat');
      await tester.pump();

      // Hero ikut berubah.
      expect(find.text('Khatam Kilat'), findsWidgets);
      expect(find.text(defaultName), findsNothing);
    },
  );

  testWidgets('tanggal target tidak pernah lebih awal dari tanggal mulai', (
    tester,
  ) async {
    await _pumpCreatePlan(tester);

    final today = todayDate();
    // Tanggal mulai bawaan = hari ini.
    expect(find.text(formatLongDate(today)), findsOneWidget);
    // Target bawaan (preset pertama, 30 hari) tampil di kolom target.
    expect(
      find.textContaining(formatLongDate(targetDateForDays(today, 30))),
      findsWidgets,
    );
  });
}

Future<void> _pumpCreatePlan(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 3600);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: QurafyTheme.light,
      home: CreatePlanPage(khatamPlanBloc: GetIt.instance<KhatamPlanBloc>()),
    ),
  );
}
