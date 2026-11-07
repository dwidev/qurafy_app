import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../../../core/services/system_notification_presenter.dart';
import '../../../../../core/services/widget_data_service.dart';
import '../../../domain/entities/khatam_overview.dart';
import '../../../domain/entities/khatam_plan.dart';
import '../../../domain/entities/schedule_filter.dart';
import '../../../domain/entities/khatam_schedule.dart';
import '../../../domain/repositories/khatam_repository.dart';
import '../../../domain/services/khatam_notification_center.dart';
import '../../../domain/usecases/cancel_plan_use_case.dart';
import '../../../domain/usecases/create_khatam_plan_use_case.dart';
import '../../../domain/usecases/get_plan_overview_use_case.dart';
import '../../../domain/usecases/get_plan_schedules_use_case.dart';
import '../../../domain/usecases/pause_plan_use_case.dart';
import '../../../domain/usecases/regenerate_plan_use_case.dart';
import '../../../domain/usecases/resume_plan_use_case.dart';
import '../../../domain/usecases/watch_plan_cancelled_use_case.dart';
import '../../../domain/usecases/watch_plan_updated_use_case.dart';
import '../../../domain/usecases/watch_schedule_completed_use_case.dart';
import '../../../domain/usecases/watch_session_created_use_case.dart';
import 'khatam_plan_event.dart';
import 'khatam_plan_state.dart';

@injectable
class KhatamPlanBloc extends Bloc<KhatamPlanEvent, KhatamPlanState> {
  final GetPlanOverviewUseCase _getPlanOverview;
  final GetPlanSchedulesUseCase _getPlanSchedules;
  final CreateKhatamPlanUseCase _createPlan;
  final RegeneratePlanUseCase _regeneratePlan;
  final PausePlanUseCase _pausePlan;
  final ResumePlanUseCase _resumePlan;
  final CancelPlanUseCase _cancelPlan;
  final WatchScheduleCompletedUseCase _watchScheduleCompleted;
  final WatchPlanCancelledUseCase _watchPlanCancelled;
  final WatchPlanUpdatedUseCase _watchPlanUpdated;
  final WatchSessionCreatedUseCase _watchSessionCreated;
  final SystemNotificationPresenter _notificationPresenter;
  final KhatamNotificationCenter _notificationCenter;
  final WidgetDataService _widgetData;

  StreamSubscription? _scheduleSubscription;
  StreamSubscription? _planCancelledSubscription;
  StreamSubscription? _planUpdatedSubscription;
  StreamSubscription? _sessionCreatedSubscription;

  KhatamPlanBloc(
    this._getPlanOverview,
    this._getPlanSchedules,
    this._createPlan,
    this._regeneratePlan,
    this._pausePlan,
    this._resumePlan,
    this._cancelPlan,
    this._watchScheduleCompleted,
    this._watchPlanCancelled,
    this._watchPlanUpdated,
    this._watchSessionCreated,
    this._notificationPresenter,
    this._notificationCenter,
    this._widgetData,
  ) : super(const KhatamPlanInitial()) {
    on<LoadActivePlanOverviewEvent>(_onLoadActivePlanOverview);
    on<LoadPlanOverviewEvent>(_onLoadPlanOverview);
    on<ChangeSchedulesFilterEvent>(_onChangeSchedulesFilter);
    on<ClearTodayFilterEvent>(_onClearTodayFilter);
    on<LoadMoreSchedulesEvent>(_onLoadMoreSchedules);
    on<ApplyScheduleCompletedEvent>(_onApplyScheduleCompleted);
    on<CreateNewKhatamPlanEvent>(_onCreateNewPlan);
    on<RegenerateKhatamPlanEvent>(_onRegeneratePlan);
    on<PauseKhatamPlanEvent>(_onPausePlan);
    on<ResumeKhatamPlanEvent>(_onResumePlan);
    on<ClearPlanActionFeedbackEvent>(_onClearPlanActionFeedback);
    on<CancelKhatamPlanEvent>(_onCancelPlan);
    on<PlanCancelledNotificationEvent>(_onPlanCancelledNotification);
    on<ApplyScheduleSessionCreatedEvent>(_onApplyScheduleSessionCreated);

    _scheduleSubscription = _watchScheduleCompleted().listen((result) {
      add(ApplyScheduleCompletedEvent(result));
    });

    _planCancelledSubscription = _watchPlanCancelled().listen((_) {
      add(const PlanCancelledNotificationEvent());
    });

    _planUpdatedSubscription = _watchPlanUpdated().listen((plan) {
      add(LoadPlanOverviewEvent(planId: plan.id));
    });

    _sessionCreatedSubscription = _watchSessionCreated().listen((session) {
      add(ApplyScheduleSessionCreatedEvent(session));
    });
  }

  @override
  Future<void> close() {
    _scheduleSubscription?.cancel();
    _planCancelledSubscription?.cancel();
    _planUpdatedSubscription?.cancel();
    _sessionCreatedSubscription?.cancel();
    return super.close();
  }

  /// Widget disinkronkan dari layar Khatam Plan, bukan Home — supaya Home tidak
  /// menambah request hanya untuk widget. Saat hari ini sudah selesai, widget
  /// menampilkan satu jadwal besok; selama belum, target hari ini yang jadi
  /// fokus dan tidak ada jadwal berikutnya.
  void _syncWidget(KhatamOverview? overview) {
    final plan = overview?.plan;
    if (overview == null || plan == null) {
      unawaited(_widgetData.clearKhatamPlan());
      return;
    }

    final today = overview.todaySchedule;
    final nextSchedules = <Map<String, Object>>[];
    if (today != null && today.isCompleted) {
      for (final item in overview.schedules) {
        if (item.dayNumber <= today.dayNumber) continue;
        nextSchedules.add({
          'day': item.dayNumber,
          'startSurah': item.startPosition.surahNameId,
          'startSurahArabic': item.startPosition.surahNameArabic,
          'startVerse': item.startPosition.verse,
          'endSurah': item.endPosition.surahNameId,
          'endSurahArabic': item.endPosition.surahNameArabic,
          'endVerse': item.endPosition.verse,
        });
        break;
      }
    }

    unawaited(
      _widgetData.updateKhatamPlan(
        name: plan.name,
        day: overview.currentDay,
        totalDays: overview.totalDays,
        percent: overview.progressPercentage.round(),
        daysRemaining: overview.remainingDays,
        streak: overview.streakDays,
        todayStartSurah: today?.startPosition.surahNameId ?? '',
        todayStartSurahArabic: today?.startPosition.surahNameArabic ?? '',
        todayStartVerse: today?.startPosition.verse ?? 0,
        todayEndSurah: today?.endPosition.surahNameId ?? '',
        todayEndSurahArabic: today?.endPosition.surahNameArabic ?? '',
        todayEndVerse: today?.endPosition.verse ?? 0,
        todayCompleted: today?.isCompleted ?? false,
        isPaused: plan.isPaused,
        nextSchedules: nextSchedules,
      ),
    );
  }

  void _onPlanCancelledNotification(
    PlanCancelledNotificationEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
    _syncWidget(null);
    emit(const KhatamPlanEmpty());
  }

  Future<void> _onLoadActivePlanOverview(
    LoadActivePlanOverviewEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded && state is! KhatamPlanEmpty) {
      emit(const KhatamPlanLoading());
    }

    final overviewResult = await _getPlanOverview(null);
    overviewResult.fold((failure) => emit(KhatamPlanError(failure.message)), (
      overview,
    ) {
      final plan = overview.plan;
      if (plan == null) {
        emit(const KhatamPlanEmpty());
      } else {
        final firstPage = _firstPage(overview);

        emit(
          KhatamPlanLoaded(
            plan: plan,
            currentSchedule: overview.todaySchedule,
            overview: overview,
            paginatedSchedules: firstPage.schedules,
            activeFilter: _defaultFilter(plan),
            activeFrom: _defaultFrom(plan),
            currentPage: 1,
            hasNextPage: firstPage.hasNextPage,
          ),
        );
      }
      _syncWidget(overview);
    });
  }

  Future<void> _onLoadPlanOverview(
    LoadPlanOverviewEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded) {
      emit(const KhatamPlanLoading());
    }
    final result = await _getPlanOverview(event.planId);

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (
      overview,
    ) {
      final plan = overview.plan;
      if (plan == null) {
        emit(const KhatamPlanEmpty());
      } else {
        final firstPage = _firstPage(overview);

        emit(
          KhatamPlanLoaded(
            plan: plan,
            currentSchedule: overview.todaySchedule,
            overview: overview,
            paginatedSchedules: firstPage.schedules,
            activeFilter: _defaultFilter(plan),
            activeFrom: _defaultFrom(plan),
            currentPage: 1,
            hasNextPage: firstPage.hasNextPage,
          ),
        );
      }
      _syncWidget(overview);
    });
  }

  /// Filter yang menyala sendiri saat layar dibuka.
  ///
  /// Hanya untuk rencana yang sudah berjalan: `from=today` menyaring
  /// `scheduled_date >= hari ini` (§3.9), sehingga rencana `upcoming` yang
  /// seluruh jadwalnya masih di masa depan akan tampil kosong tanpa sebab —
  /// untuk itu timeline-nya tetap dibuka utuh.
  String _defaultFilter(KhatamPlan plan) =>
      plan.isUpcoming ? ScheduleFilter.all : ScheduleFilter.today;

  /// `from` yang menyertai [_defaultFilter].
  String? _defaultFrom(KhatamPlan plan) =>
      plan.isUpcoming ? null : khatamSchedulesFromToday;

  /// Apakah masih ada jadwal setelah halaman pertama dari overview.
  ///
  /// Diambil langsung dari `schedulesSummary.hasNext` (§3.5): ia bernilai
  /// `true` bila `schedules[]` belum memuat seluruh `remaining`, dan `false`
  /// saat `remaining <= 10` karena semuanya sudah dikirim. Klien tidak perlu
  /// menghitung sendiri — `total` dan `daysRemaining` justru dilarang dipakai
  /// sebagai batas pagination (§3.9).
  bool _hasMoreThanFirstPage(KhatamOverview overview) =>
      overview.schedulesSummary.hasNext;

  /// Siapkan halaman pertama timeline dari `overview.schedules` (10 hari mulai
  /// hari ini, §3.5) beserta penanda ada-tidaknya halaman berikutnya.
  ({List<KhatamSchedule> schedules, bool hasNextPage}) _firstPage(
    KhatamOverview overview,
  ) {
    return (
      schedules: overview.schedules,
      hasNextPage: _hasMoreThanFirstPage(overview),
    );
  }

  Future<void> _onChangeSchedulesFilter(
    ChangeSchedulesFilterEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded) return;
    final currentState = state as KhatamPlanLoaded;
    if (currentState.activeFilter == event.filter) return;

    // `'today'` adalah filter tanggal, bukan status: kirim `from=today`
    // dengan `status=all` agar seluruh jadwal mulai hari ini ikut (§3.9).
    final isToday = event.filter == ScheduleFilter.today;
    final status = ScheduleFilter.wireStatus(event.filter);
    final from = isToday ? khatamSchedulesFromToday : null;

    emit(
      currentState.copyWith(
        activeFilter: event.filter,
        activeFrom: from,
        clearActiveFrom: from == null,
        currentPage: 1,
        isLoadingMoreSchedules: true,
      ),
    );

    final result = await _getPlanSchedules(
      GetPlanSchedulesParams(
        planId: currentState.plan.id,
        page: 1,
        limit: 10,
        status: status,
        from: from,
      ),
    );

    result.fold(
      (failure) {
        // Kembalikan filter sebelumnya supaya chip tidak menyala untuk data
        // yang gagal dimuat.
        emit(
          currentState.copyWith(
            isLoadingMoreSchedules: false,
            activeFilter: currentState.activeFilter,
            activeFrom: currentState.activeFrom,
            clearActiveFrom: currentState.activeFrom == null,
          ),
        );
      },
      (pagination) {
        emit(
          currentState.copyWith(
            activeFilter: event.filter,
            activeFrom: from,
            clearActiveFrom: from == null,
            paginatedSchedules: pagination.schedules,
            currentPage: pagination.page,
            hasNextPage: pagination.hasNextPage,
            isLoadingMoreSchedules: false,
          ),
        );
      },
    );
  }

  /// Menutup chip "Hari ini" — sama dengan memilih seluruh jadwal, hanya saja
  /// dipicu dari tombol tutup tanpa membuka sheet filter.
  Future<void> _onClearTodayFilter(
    ClearTodayFilterEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    await _onChangeSchedulesFilter(
      const ChangeSchedulesFilterEvent('all'),
      emit,
    );
  }

  Future<void> _onLoadMoreSchedules(
    LoadMoreSchedulesEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded) return;
    final currentState = state as KhatamPlanLoaded;
    if (currentState.isLoadingMoreSchedules) return;

    // Batas atas per mode (insight BE):
    // - "Hari ini"  → `schedulesSummary.remaining`, dan `hasNext` menentukan
    //   apakah overview sudah memuat semuanya (§3.5).
    // - "Semua"     → `schedulesSummary.total` (mencakup hari yang lewat).
    // - Filter status → summary status masing-masing.
    final summary = currentState.overview?.schedulesSummary;
    final summaryTotal = switch (currentState.activeFilter) {
      ScheduleFilter.today => summary?.remaining ?? 0,
      ScheduleFilter.completed => summary?.completed ?? 0,
      ScheduleFilter.upcoming => summary?.upcoming ?? 0,
      _ => summary?.total ?? 0,
    };

    final canLoadMore =
        currentState.hasNextPage ||
        summaryTotal > currentState.paginatedSchedules.length;

    if (!canLoadMore) return;

    emit(currentState.copyWith(isLoadingMoreSchedules: true));

    // Filter 'all' bisa dilayani dari memori lebih dulu: `overview.schedules`
    // sudah memuat 10 hari mulai hari ini. Mode "Hari ini" tidak memakai jalur
    // ini — `from=today` membuat server yang menentukan himpunannya, dan
    // `meta.hasNextPage`-nya yang menghentikan pagination (§3.9).
    if (currentState.activeFilter == ScheduleFilter.all &&
        currentState.overview != null &&
        currentState.overview!.schedules.length >
            currentState.paginatedSchedules.length) {
      final startIndex = currentState.paginatedSchedules.length;
      final nextSlice = currentState.overview!.schedules
          .skip(startIndex)
          .take(10)
          .toList();
      final hasNext =
          currentState.overview!.schedules.length >
          (startIndex + nextSlice.length);

      emit(
        currentState.copyWith(
          paginatedSchedules: [
            ...currentState.paginatedSchedules,
            ...nextSlice,
          ],
          currentPage: currentState.currentPage + 1,
          hasNextPage: hasNext,
          isLoadingMoreSchedules: false,
        ),
      );
      return;
    }

    final nextPage = currentState.currentPage + 1;
    final result = await _getPlanSchedules(
      GetPlanSchedulesParams(
        planId: currentState.plan.id,
        page: nextPage,
        limit: 10,
        status: ScheduleFilter.wireStatus(currentState.activeFilter),
        from: currentState.activeFrom,
      ),
    );

    result.fold(
      (failure) {
        emit(currentState.copyWith(isLoadingMoreSchedules: false));
      },
      (pagination) {
        final combined = [
          ...currentState.paginatedSchedules,
          ...pagination.schedules,
        ];
        emit(
          currentState.copyWith(
            paginatedSchedules: combined,
            currentPage: pagination.page,
            hasNextPage: pagination.hasNextPage,
            isLoadingMoreSchedules: false,
          ),
        );
      },
    );
  }

  void _onApplyScheduleCompleted(
    ApplyScheduleCompletedEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
    if (state is! KhatamPlanLoaded) return;

    final currentState = state as KhatamPlanLoaded;
    final updatedOverview = currentState.overview?.applyScheduleCompleted(
      event.result,
    );

    final updatedPaginated = currentState.paginatedSchedules.map((s) {
      if (s.id == event.result.scheduleId) {
        return s.applyScheduleCompleted(event.result);
      }
      return s;
    }).toList();

    emit(
      currentState.copyWith(
        plan: updatedOverview?.plan ?? currentState.plan,
        currentSchedule:
            updatedOverview?.todaySchedule ?? currentState.currentSchedule,
        overview: updatedOverview,
        paginatedSchedules: updatedPaginated,
      ),
    );
    _syncWidget(updatedOverview);
  }

  void _onApplyScheduleSessionCreated(
    ApplyScheduleSessionCreatedEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
    if (state is! KhatamPlanLoaded) return;

    final currentState = state as KhatamPlanLoaded;
    final updatedOverview = currentState.overview?.applyReadingSession(
      event.session,
    );

    final updatedPaginated = currentState.paginatedSchedules.map((s) {
      if (s.id == event.session.scheduleId) {
        return s.applyReadingSession(event.session);
      }
      return s;
    }).toList();

    emit(
      currentState.copyWith(
        plan: currentState.plan,
        currentSchedule:
            updatedOverview?.todaySchedule ?? currentState.currentSchedule,
        overview: updatedOverview,
        paginatedSchedules: updatedPaginated,
      ),
    );
    _syncWidget(updatedOverview);
  }

  Future<void> _onCreateNewPlan(
    CreateNewKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _createPlan(event.params);

    await result.fold(
      (failure) async => emit(KhatamPlanError(failure.message)),
      (data) async {
        // `firstPlanNotification` hanya hadir saat ini plan pertama pengguna;
        // ketiadaannya berarti tidak ada notifikasi yang perlu dimunculkan.
        // Teksnya dipakai apa adanya dari server (`BR-NOTIF-3`).
        final notification = data.firstPlanNotification;
        if (notification == null) return;

        await _notificationPresenter.show(
          title: notification.title,
          body: notification.body,
          category: notification.category,
          notificationId: notification.notificationId,
        );
      },
    );
  }

  Future<void> _onRegeneratePlan(
    RegenerateKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _regeneratePlan(
      RegeneratePlanParams(
        planId: event.planId,
        targetDate: event.targetDate,
        operation: event.operation.wireValue,
      ),
    );

    // Smart Recovery bebas untuk semua paket — tidak ada lagi penolakan kuota
    // (`docs/api-contract.md` §3.6). Counter/lastSmartRecoveryAt tetap dikirim
    // server sebagai telemetri saja, bukan dasar gating.
    await result.fold(
      (failure) async => emit(KhatamPlanError(failure.message)),
      (plan) async {
        await _notificationCenter.smartRecoveryApplied(
          newTargetDate: plan.targetDate,
        );
      },
    );
  }

  /// Jeda tidak memuat overview: responsnya cukup membawa `plan`, dan overview
  /// terbaru menyusul lewat kabar `onPlanUpdated` (satu-satunya pemuatan, agar
  /// tak ada dua hit untuk aksi yang sama).
  Future<void> _onPausePlan(
    PauseKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    final current = state;
    if (current is! KhatamPlanLoaded) return;

    emit(current.copyWith(isActionInProgress: true, clearActionFeedback: true));

    final result = await _pausePlan(
      PausePlanParams(
        planId: event.planId,
        endDate: event.endDate,
        reason: event.reason,
        reasonNote: event.reasonNote,
        requestId: event.requestId,
      ),
    );

    await result.fold(
      (failure) async =>
          emit(current.copyWith(actionError: _pauseErrorMessage(failure))),
      (pause) async {
        emit(
          current.copyWith(
            plan: pause.plan,
            isActionInProgress: false,
            pauseResult: pause,
          ),
        );

        await _notificationCenter.planPaused(
          projectedTargetDate: pause.projectedTargetDate,
        );
      },
    );
  }

  /// Pesan penolakan kuota jeda (§3.13) yang menenangkan, bukan menghakimi.
  ///
  /// Nada: mengakui pengguna butuh jeda, lalu menawarkan langkah berikutnya —
  /// tanpa kata "gagal", "dilarang", atau ancaman kehilangan bacaan. Angka
  /// batas **tidak** di-hardcode di sini: sheet sudah menampilkannya dari
  /// `/me/entitlements` → `limits`, sedangkan pesan server turut menyebut
  /// nilainya. Kode lain jatuh ke pesan server apa adanya.
  String _pauseErrorMessage(Failure failure) {
    return switch (failure.code) {
      'PAUSE_DURATION_EXCEEDED' =>
        'Satu kali jeda paketmu sudah mencapai batas maksimalnya. Pilih '
            'tanggal yang lebih dekat, atau lanjut jeda setelah ini.',
      'PAUSE_COUNT_EXCEEDED' =>
        'Kuota jeda rencana ini sudah terpakai penuh. Jeda bacaanmu tetap '
            'aman — setelah jeda ini selesai, rencana lanjut seperti biasa.',
      'PAUSE_TOTAL_SHIFT_EXCEEDED' =>
        'Tanggal target rencana ini sudah bergeser sejauh yang bisa paketmu '
            'tampung. Kamu bisa menyesuaikan jadwal lewat Smart Recovery.',
      _ => failure.message,
    };
  }

  Future<void> _onResumePlan(
    ResumeKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    final current = state;
    if (current is! KhatamPlanLoaded) return;

    emit(current.copyWith(isActionInProgress: true, clearActionFeedback: true));

    final result = await _resumePlan(
      ResumePlanParams(planId: event.planId, requestId: event.requestId),
    );

    await result.fold(
      (failure) async => emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: failure.message,
        ),
      ),
      (resume) async {
        emit(
          current.copyWith(
            plan: resume.plan,
            isActionInProgress: false,
            resumeResult: resume,
          ),
        );

        await _notificationCenter.planResumed(
          newTargetDate: resume.newTargetDate,
          shiftDays: resume.shiftDays,
        );
      },
    );
  }

  void _onClearPlanActionFeedback(
    ClearPlanActionFeedbackEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
    final current = state;
    if (current is! KhatamPlanLoaded) return;

    emit(current.copyWith(clearActionFeedback: true));
  }

  Future<void> _onCancelPlan(
    CancelKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _cancelPlan(event.planId);

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (_) {
      _syncWidget(null);
      emit(const KhatamPlanEmpty());
    });
  }
}
