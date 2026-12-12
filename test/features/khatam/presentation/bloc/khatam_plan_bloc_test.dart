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
import 'package:qurafy_app/features/khatam/domain/entities/schedule_filter.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';
import 'package:qurafy_app/features/khatam/domain/entities/resume_result.dart';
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

  final schedule1 = KhatamSchedule(
    id: 's-1',
    planId: 'p-1',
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
        startPosition: Position(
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
    registerFallbackValue(const ResumePlanParams(planId: 'p-1'));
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
    registerFallbackValue('');
    registerFallbackValue(0);
    registerFallbackValue(false);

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
        language: any(named: 'language'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockNotificationCenter.planResumed(
        newTargetDate: any(named: 'newTargetDate'),
        shiftDays: any(named: 'shiftDays'),
        language: any(named: 'language'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockNotificationCenter.smartRecoveryApplied(
        newTargetDate: any(named: 'newTargetDate'),
        language: any(named: 'language'),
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

  group('KhatamPlanBloc Schedules Filter — from=today (§3.9)', () {
    /// Rencana yang belum mulai: seluruh jadwalnya di masa depan.
    final upcomingPlan = plan.copyWith(status: 'upcoming');

    /// Params yang benar-benar dikirim ke usecase, urut sesuai pemanggilan.
    late List<GetPlanSchedulesParams> sentParams;

    setUp(() {
      sentParams = [];
      when(() => mockGetPlanSchedules(any())).thenAnswer((invocation) async {
        sentParams.add(
          invocation.positionalArguments.first as GetPlanSchedulesParams,
        );
        return Right(pagination);
      });
    });

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'user tanpa plan: KhatamPlanEmpty, bukan error',
      build: () {
        when(() => mockGetPlanOverview(null)).thenAnswer(
          (_) async => const Left(
            ServerFailure(
              message: 'No active khatam plan found.',
              code: 'KHATAM_PLAN_NOT_FOUND',
            ),
          ),
        );
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(LoadActivePlanOverviewEvent(language: 'id')),
      expect: () => [const KhatamPlanLoading(), const KhatamPlanEmpty()],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'cache plan usang (404) dari LoadPlanOverview juga menjadi empty',
      build: () {
        when(() => mockGetPlanOverview('stale-plan')).thenAnswer(
          (_) async => const Left(
            ServerFailure(
              message: 'No active khatam plan found.',
              code: 'KHATAM_NO_ACTIVE_PLAN',
            ),
          ),
        );
        return khatamPlanBloc;
      },
      act: (bloc) =>
          bloc.add(LoadPlanOverviewEvent(planId: 'stale-plan', language: 'id')),
      expect: () => [const KhatamPlanLoading(), const KhatamPlanEmpty()],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'error 500 tetap KhatamPlanError',
      build: () {
        when(() => mockGetPlanOverview(null)).thenAnswer(
          (_) async => const Left(
            ServerFailure(message: 'Server rusak', code: 'SERVER_ERROR'),
          ),
        );
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(LoadActivePlanOverviewEvent(language: 'id')),
      expect: () => [
        const KhatamPlanLoading(),
        isA<KhatamPlanError>().having(
          (state) => state.code,
          'code',
          'SERVER_ERROR',
        ),
      ],
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'rencana berjalan dibuka dengan filter Hari ini menyala',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(LoadActivePlanOverviewEvent(language: 'id')),
      verify: (bloc) {
        final loaded = bloc.state as KhatamPlanLoaded;
        expect(loaded.activeFrom, khatamSchedulesFromToday);
        expect(loaded.activeFilter, ScheduleFilter.today);
        expect(loaded.isTodayFilterActive, isTrue);
        // Chip di header hanya menyala bila filter bukan 'all'.
        expect(loaded.activeFilter, isNot(ScheduleFilter.all));
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'rencana upcoming tidak memakai filter Hari ini agar timeline utuh',
      build: () {
        when(
          () => mockGetPlanOverview(null),
        ).thenAnswer((_) async => Right(overview.copyWith(plan: upcomingPlan)));
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(LoadActivePlanOverviewEvent(language: 'id')),
      verify: (bloc) {
        final loaded = bloc.state as KhatamPlanLoaded;
        expect(loaded.activeFrom, isNull);
        expect(loaded.activeFilter, ScheduleFilter.all);
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'menutup chip Hari ini kembali ke semua jadwal tanpa from',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ClearTodayFilterEvent());
      },
      verify: (bloc) {
        final loaded = bloc.state as KhatamPlanLoaded;
        expect(loaded.activeFrom, isNull);
        expect(loaded.activeFilter, 'all');
        expect(sentParams.single.from, isNull);
        expect(sentParams.single.status, 'all');
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'memilih Hari ini setelah menutupnya mengirim from=today, status all',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ClearTodayFilterEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ChangeSchedulesFilterEvent(ScheduleFilter.today));
      },
      verify: (bloc) {
        // Request pertama: tutup chip (tanpa from). Kedua: Hari ini dipilih
        // lagi dari sheet filter.
        expect(sentParams.length, 2);
        expect(sentParams.first.from, isNull);
        expect(sentParams.last.from, khatamSchedulesFromToday);
        expect(sentParams.last.status, 'all');
        expect((bloc.state as KhatamPlanLoaded).isTodayFilterActive, isTrue);
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'memilih Hari ini saat sudah aktif tidak memicu request baru',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ChangeSchedulesFilterEvent(ScheduleFilter.today));
      },
      verify: (bloc) {
        expect(sentParams, isEmpty);
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'memilih status lain menghapus from',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ChangeSchedulesFilterEvent('completed'));
      },
      verify: (bloc) {
        expect(sentParams.single.from, isNull);
        expect(sentParams.single.status, 'completed');
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'load more saat Hari ini aktif membawa from dan tidak memakai data '
      'overview yang tidak tersaring',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overview));
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LoadMoreSchedulesEvent());
      },
      verify: (bloc) {
        // Daftar hanya 1 baris, jadi halaman pertama sudah habis: load more
        // berhenti tanpa request — bukan meminjam sisa `overview.schedules`.
        expect(sentParams, isEmpty);
      },
    );

    /// Overview berisi 10 hari mulai hari ini dengan `remaining` > 10, bentuk
    /// yang dikirim BE ketika masih ada halaman berikutnya (§3.5).
    KhatamOverview overviewWithTenSchedules({
      int remaining = 27,
      bool hasNext = true,
    }) {
      final schedules = List<KhatamSchedule>.generate(
        10,
        (i) => schedule1.copyWith(
          id: 's-${i + 1}',
          dayNumber: i + 1,
          scheduledDate: DateTime.now().add(Duration(days: i)),
        ),
      );
      return overview.copyWith(
        schedules: schedules,
        schedulesSummary: overview.schedulesSummary.copyWith(
          remaining: remaining,
          hasNext: hasNext,
        ),
      );
    }

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'schedulesSummary.hasNext dari server menentukan halaman berikutnya',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overviewWithTenSchedules()));
        return khatamPlanBloc;
      },
      act: (bloc) => bloc.add(LoadActivePlanOverviewEvent(language: 'id')),
      verify: (bloc) {
        final loaded = bloc.state as KhatamPlanLoaded;
        expect(loaded.paginatedSchedules.length, 10);
        // Klien tidak menebak dari panjang daftar: `hasNext` yang menentukan.
        expect(loaded.hasNextPage, isTrue);
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'sisa hari <= 10 ditandai hasNext=false sehingga load more tidak jalan',
      build: () {
        when(() => mockGetPlanOverview(null)).thenAnswer(
          (_) async =>
              Right(overviewWithTenSchedules(remaining: 8, hasNext: false)),
        );
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LoadMoreSchedulesEvent());
      },
      verify: (bloc) {
        expect((bloc.state as KhatamPlanLoaded).hasNextPage, isFalse);
        expect(sentParams, isEmpty);
      },
    );

    blocTest<KhatamPlanBloc, KhatamPlanState>(
      'load more mode Hari ini memakai from=today dan berhenti dari meta server',
      build: () {
        when(() => mockGetPlanOverview(null))
            .thenAnswer((_) async => Right(overviewWithTenSchedules()));
        when(() => mockGetPlanSchedules(any())).thenAnswer((invocation) async {
          sentParams.add(
            invocation.positionalArguments.first as GetPlanSchedulesParams,
          );
          // Server yang menentukan sisa hari lewat meta (§3.9), bukan klien.
          return const Right(
            KhatamSchedulesPagination(
              schedules: [],
              page: 2,
              limit: 10,
              totalItems: 27,
              totalPages: 3,
              hasNextPage: false,
            ),
          );
        });
        return khatamPlanBloc;
      },
      act: (bloc) async {
        bloc.add(LoadActivePlanOverviewEvent(language: 'id'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LoadMoreSchedulesEvent());
      },
      verify: (bloc) {
        expect(sentParams.single.from, khatamSchedulesFromToday);
        expect(sentParams.single.status, 'all');
        expect(sentParams.single.page, 2);
        // Server bilang habis → pagination berhenti, tidak mengulang.
        expect((bloc.state as KhatamPlanLoaded).hasNextPage, isFalse);
      },
    );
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
          // Rencana `active` dibuka dengan chip "Hari ini" menyala (§3.9).
          activeFilter: ScheduleFilter.today,
          activeFrom: khatamSchedulesFromToday,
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
              startPosition: const Position(
                page: 1,
                surah: 1,
                verse: 1,
                juz: 1,
                surahNameId: 'Al-Fatihah',
                surahNameArabic: 'الفاتحة',
              ),
            ),
            language: 'id',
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
          activeFilter: ScheduleFilter.today,
          activeFrom: khatamSchedulesFromToday,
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
            startPosition: const Position(
              page: 1,
              surah: 1,
              verse: 1,
              juz: 1,
              surahNameId: 'Al-Fatihah',
              surahNameArabic: 'الفاتحة',
            ),
          ),
          language: 'id',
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
            startPosition: const Position(
              page: 1,
              surah: 1,
              verse: 1,
              juz: 1,
              surahNameId: 'Al-Fatihah',
              surahNameArabic: 'الفاتحة',
            ),
          ),
          language: 'id',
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
          language: 'id',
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
          language: 'id',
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
          language: 'id',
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
        PauseKhatamPlanEvent(
          planId: 'p-1',
          endDate: DateTime(2026, 9, 20),
          language: 'id',
        ),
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
        PauseKhatamPlanEvent(
          planId: 'p-1',
          endDate: DateTime(2026, 9, 20),
          language: 'id',
        ),
      );
      final state = await errored;

      expect((state as KhatamPlanLoaded).actionError, 'raw server');
    });
  });

  group('KhatamPlanBloc Resume Plan notifications', () {
    Future<void> resumeWithShift(int shiftDays) async {
      when(() => mockGetPlanOverview('p-1'))
          .thenAnswer((_) async => Right(overview));
      when(() => mockResumePlan(any())).thenAnswer(
        (_) async => Right(
          ResumeResult(
            plan: plan,
            oldTargetDate: DateTime(2026, 10, 6),
            newTargetDate: DateTime(2026, 10, 6).add(Duration(days: shiftDays)),
            shiftDays: shiftDays,
          ),
        ),
      );

      final loaded = khatamPlanBloc.stream.firstWhere(
        (state) => state is KhatamPlanLoaded,
      );
      planUpdatedStreamController.add(plan);
      await loaded;

      final resumed = khatamPlanBloc.stream.firstWhere(
        (state) => state is KhatamPlanLoaded && state.resumeResult != null,
      );
      khatamPlanBloc.add(ResumeKhatamPlanEvent(planId: 'p-1', language: 'id'));
      await resumed;
    }

    test('tanpa pergeseran target tidak mengirim notifikasi', () async {
      await resumeWithShift(0);

      verifyNever(
        () => mockNotificationCenter.planResumed(
          newTargetDate: DateTime(2026, 10, 6),
          shiftDays: 0,
          language: 'id',
        ),
      );
    });

    test('dengan pergeseran target mengirim notifikasi', () async {
      await resumeWithShift(3);

      verify(
        () => mockNotificationCenter.planResumed(
          newTargetDate: DateTime(2026, 10, 9),
          shiftDays: 3,
          language: 'id',
        ),
      ).called(1);
    });
  });
}
