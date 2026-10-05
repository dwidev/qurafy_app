import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../../../core/services/system_notification_presenter.dart';
import '../../../domain/entities/khatam_overview.dart';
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
  ) : super(const KhatamPlanInitial()) {
    on<LoadActivePlanOverviewEvent>(_onLoadActivePlanOverview);
    on<LoadPlanOverviewEvent>(_onLoadPlanOverview);
    on<ChangeSchedulesFilterEvent>(_onChangeSchedulesFilter);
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

  void _onPlanCancelledNotification(
    PlanCancelledNotificationEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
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
        final initialSchedules = overview.schedules.take(10).toList();
        final hasNext = overview.schedules.length > 10;

        emit(
          KhatamPlanLoaded(
            plan: plan,
            currentSchedule: overview.todaySchedule,
            overview: overview,
            paginatedSchedules: initialSchedules,
            activeFilter: 'all',
            currentPage: 1,
            hasNextPage: hasNext,
          ),
        );
      }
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
        final initialSchedules = overview.schedules.take(10).toList();
        final hasNext = overview.schedules.length > 10;

        emit(
          KhatamPlanLoaded(
            plan: plan,
            currentSchedule: overview.todaySchedule,
            overview: overview,
            paginatedSchedules: initialSchedules,
            activeFilter: 'all',
            currentPage: 1,
            hasNextPage: hasNext,
          ),
        );
      }
    });
  }

  Future<void> _onChangeSchedulesFilter(
    ChangeSchedulesFilterEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded) return;
    final currentState = state as KhatamPlanLoaded;
    if (currentState.activeFilter == event.status) return;

    emit(
      currentState.copyWith(
        activeFilter: event.status,
        currentPage: 1,
        isLoadingMoreSchedules: true,
      ),
    );

    final result = await _getPlanSchedules(
      GetPlanSchedulesParams(
        planId: currentState.plan.id,
        page: 1,
        limit: 10,
        status: event.status,
      ),
    );

    result.fold(
      (failure) {
        emit(currentState.copyWith(isLoadingMoreSchedules: false));
      },
      (pagination) {
        emit(
          currentState.copyWith(
            activeFilter: event.status,
            paginatedSchedules: pagination.schedules,
            currentPage: pagination.page,
            hasNextPage: pagination.hasNextPage,
            isLoadingMoreSchedules: false,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMoreSchedules(
    LoadMoreSchedulesEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded) return;
    final currentState = state as KhatamPlanLoaded;
    if (currentState.isLoadingMoreSchedules) return;

    final summaryTotal = currentState.activeFilter == 'upcoming'
        ? currentState.overview?.schedulesSummary.upcoming ?? 0
        : currentState.activeFilter == 'completed'
        ? currentState.overview?.schedulesSummary.completed ?? 0
        : (currentState.overview?.schedulesSummary.total != null &&
                  currentState.overview!.schedulesSummary.total > 0
              ? currentState.overview!.schedulesSummary.total
              : (currentState.overview?.schedules.length ??
                    currentState.overview?.totalDays ??
                    0));

    final canLoadMore =
        currentState.hasNextPage ||
        (summaryTotal > currentState.paginatedSchedules.length);

    if (!canLoadMore) return;

    emit(currentState.copyWith(isLoadingMoreSchedules: true));

    // Jika filter 'all' dan overview sudah memiliki sisa schedules di memori
    if (currentState.activeFilter == 'all' &&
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
        status: currentState.activeFilter,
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

  /// Jeda dan lanjut sama-sama mengubah jadwal dan target, jadi keduanya
  /// menyegarkan overview lebih dulu lalu memancarkan satu state yang sudah
  /// lengkap — bukan dua kali pancar yang membuat dialog sempat tertutup.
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
      (failure) async => emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: _pauseErrorMessage(failure),
        ),
      ),
      (pause) async {
        final overview = await _fetchOverview(event.planId);

        emit(
          current.copyWith(
            plan: overview?.plan ?? pause.plan,
            overview: overview ?? current.overview,
            currentSchedule: overview?.todaySchedule ?? current.currentSchedule,
            paginatedSchedules: overview != null
                ? overview.schedules.take(10).toList()
                : current.paginatedSchedules,
            hasNextPage: overview != null
                ? overview.schedules.length > 10
                : current.hasNextPage,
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
        final overview = await _fetchOverview(event.planId);

        emit(
          current.copyWith(
            plan: overview?.plan ?? resume.plan,
            overview: overview ?? current.overview,
            currentSchedule: overview?.todaySchedule ?? current.currentSchedule,
            paginatedSchedules: overview != null
                ? overview.schedules.take(10).toList()
                : current.paginatedSchedules,
            hasNextPage: overview != null
                ? overview.schedules.length > 10
                : current.hasNextPage,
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

  /// Kegagalan refresh tidak menghapus plan yang sudah tampil: pemanggil jatuh
  /// ke data lama.
  Future<KhatamOverview?> _fetchOverview(String planId) async {
    final result = await _getPlanOverview(planId);

    return result.fold((_) => null, (overview) => overview);
  }

  Future<void> _onCancelPlan(
    CancelKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _cancelPlan(event.planId);

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (_) {
      emit(const KhatamPlanEmpty());
    });
  }
}
