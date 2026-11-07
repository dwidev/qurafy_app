import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/core/services/widget_data_service.dart';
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

class MockWidgetDataService extends Mock implements WidgetDataService {}

void main() {
  final sl = GetIt.instance;

  setUpAll(() {
    registerFallbackValue(const GetPlanSchedulesParams(planId: 'plan-1'));
    registerFallbackValue('');
    registerFallbackValue(0);
    registerFallbackValue(false);
    registerFallbackValue(<Map<String, Object>>[]);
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

    final widgetData = MockWidgetDataService();
    when(
      () => widgetData.updateKhatamPlan(
        name: any(named: 'name'),
        day: any(named: 'day'),
        totalDays: any(named: 'totalDays'),
        percent: any(named: 'percent'),
        daysRemaining: any(named: 'daysRemaining'),
        streak: any(named: 'streak'),
        todayStartSurah: any(named: 'todayStartSurah'),
        todayStartSurahArabic: any(named: 'todayStartSurahArabic'),
        todayStartVerse: any(named: 'todayStartVerse'),
        todayEndSurah: any(named: 'todayEndSurah'),
        todayEndSurahArabic: any(named: 'todayEndSurahArabic'),
        todayEndVerse: any(named: 'todayEndVerse'),
        todayCompleted: any(named: 'todayCompleted'),
        isPaused: any(named: 'isPaused'),
        nextSchedules: any(named: 'nextSchedules'),
      ),
    ).thenAnswer((_) async {});
    when(() => widgetData.clearKhatamPlan()).thenAnswer((_) async {});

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
        widgetData,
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

      expect(find.text('Rencana Baru'), findsOneWidget);
      expect(find.text('Detail rencana'), findsOneWidget);
      expect(find.text('Titik awal bacaan'), findsOneWidget);

      // Kartu ringkasan & tombol ada di bawah; ListView membuang anak yang
      // jauh dari viewport, jadi gulir dulu sebelum memeriksanya.
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.text('Buat Rencana Khatam'), findsOneWidget);
    },
  );

  testWidgets('ringkasan tidak membuat nama bawaan — tampil "Belum diisi"', (
    tester,
  ) async {
    await _pumpCreatePlan(tester);

    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();

    expect(find.text('Belum diisi'), findsOneWidget);
    expect(find.textContaining('Target Khatam'), findsNothing);
  });

  testWidgets('tombol Buat Rencana Khatam nonaktif saat nama plan kosong', (
    tester,
  ) async {
    await _pumpCreatePlan(tester);

    final list = find.byType(ListView).first;
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();

    ElevatedButton saveButton() => tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Buat Rencana Khatam'),
        matching: find.byType(ElevatedButton),
      ),
    );

    // Nama kosong → tombol mati, tidak ada nama bawaan yang dipakai.
    expect(saveButton().onPressed, isNull);

    // Isi nama → tombol siap ditekan.
    await tester.drag(list, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Khatam Kilat');
    await tester.pump();

    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(saveButton().onPressed, isNotNull);
  });

  testWidgets(
    'kartu ringkasan menampilkan nama plan secara live saat diketik',
    (tester) async {
      await _pumpCreatePlan(tester);

      final list = find.byType(ListView).first;

      await tester.drag(list, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Belum diisi'), findsOneWidget);

      // Kembali ke atas untuk mengetik nama, lalu cek ringkasan ikut berubah.
      await tester.drag(list, const Offset(0, 2000));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Khatam Kilat');
      await tester.pump();

      await tester.drag(list, const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(find.text('Khatam Kilat'), findsWidgets);
      expect(find.text('Belum diisi'), findsNothing);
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

  testWidgets('template mengisi nama & durasi awal di form', (tester) async {
    await _pumpCreatePlan(
      tester,
      initialName: 'Khatam Tiga Bulan',
      initialDurationDays: 90,
    );

    final today = todayDate();

    // Nama saran template mengisi field nama.
    expect(find.text('Khatam Tiga Bulan'), findsWidgets);

    // Target mengikuti durasi template (90 hari), bukan bawaan 30.
    expect(
      find.textContaining(formatLongDate(targetDateForDays(today, 90))),
      findsWidgets,
    );
    expect(
      find.textContaining(formatLongDate(targetDateForDays(today, 30))),
      findsNothing,
    );
  });

  testWidgets('durasi template yang bukan preset tetap terpasang', (
    tester,
  ) async {
    // 365 hari bukan salah satu `planDurationPresets` ([30, 60, 90, 180]);
    // form harus tetap memakai durasi ini alih-alih jatuh ke bawaan.
    await _pumpCreatePlan(
      tester,
      initialName: 'Satu Tahun Santai',
      initialDurationDays: 365,
    );

    final today = todayDate();
    expect(
      find.textContaining(formatLongDate(targetDateForDays(today, 365))),
      findsWidgets,
    );
  });
}

Future<void> _pumpCreatePlan(
  WidgetTester tester, {
  String? initialName,
  int? initialDurationDays,
}) async {
  tester.view.physicalSize = const Size(1080, 3600);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: QurafyTheme.light,
      home: CreatePlanPage(
        khatamPlanBloc: GetIt.instance<KhatamPlanBloc>(),
        initialName: initialName,
        initialDurationDays: initialDurationDays,
      ),
    ),
  );
}
