import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/khatam_overview.dart';
import '../../../domain/entities/khatam_plan.dart';
import '../../../domain/entities/khatam_schedule.dart';
import '../../../domain/usecases/cancel_plan_use_case.dart';
import '../../../domain/usecases/create_khatam_plan_use_case.dart';
import '../../../domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../domain/usecases/get_plan_overview_use_case.dart';
import '../../../domain/usecases/regenerate_plan_use_case.dart';
import '../../../domain/usecases/watch_plan_cancelled_use_case.dart';
import '../../../domain/usecases/watch_plan_updated_use_case.dart';
import '../../../domain/usecases/watch_schedule_completed_use_case.dart';
import 'khatam_plan_event.dart';
import 'khatam_plan_state.dart';

@injectable
class KhatamPlanBloc extends Bloc<KhatamPlanEvent, KhatamPlanState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;
  final GetPlanOverviewUseCase _getPlanOverview;
  final CreateKhatamPlanUseCase _createPlan;
  final RegeneratePlanUseCase _regeneratePlan;
  final CancelPlanUseCase _cancelPlan;
  final WatchScheduleCompletedUseCase _watchScheduleCompleted;
  final WatchPlanCancelledUseCase _watchPlanCancelled;
  final WatchPlanUpdatedUseCase _watchPlanUpdated;

  StreamSubscription? _scheduleSubscription;
  StreamSubscription? _planCancelledSubscription;
  StreamSubscription? _planUpdatedSubscription;

  KhatamPlanBloc(
    this._getActivePlan,
    this._getPlanOverview,
    this._createPlan,
    this._regeneratePlan,
    this._cancelPlan,
    this._watchScheduleCompleted,
    this._watchPlanCancelled,
    this._watchPlanUpdated,
  ) : super(const KhatamPlanInitial()) {
    on<LoadActiveKhatamPlanEvent>(_onLoadActivePlan);
    on<LoadActivePlanOverviewEvent>(_onLoadActivePlanOverview);
    on<LoadPlanOverviewEvent>(_onLoadPlanOverview);
    on<ApplyScheduleCompletedEvent>(_onApplyScheduleCompleted);
    on<CreateNewKhatamPlanEvent>(_onCreateNewPlan);
    on<RegenerateKhatamPlanEvent>(_onRegeneratePlan);
    on<CancelKhatamPlanEvent>(_onCancelPlan);
    on<PlanCancelledNotificationEvent>(_onPlanCancelledNotification);

    _scheduleSubscription = _watchScheduleCompleted().listen((result) {
      add(ApplyScheduleCompletedEvent(result));
    });

    _planCancelledSubscription = _watchPlanCancelled().listen((_) {
      add(const PlanCancelledNotificationEvent());
    });

    _planUpdatedSubscription = _watchPlanUpdated().listen((plan) {
      add(LoadPlanOverviewEvent(plan.id));
    });
  }

  @override
  Future<void> close() {
    _scheduleSubscription?.cancel();
    _planCancelledSubscription?.cancel();
    _planUpdatedSubscription?.cancel();
    return super.close();
  }

  void _onPlanCancelledNotification(
    PlanCancelledNotificationEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
    emit(const KhatamPlanEmpty());
  }

  Future<void> _onLoadActivePlan(
    LoadActiveKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded && state is! KhatamPlanEmpty) {
      emit(const KhatamPlanLoading());
    }
    final result = await _getActivePlan(event.forceRefresh);

    await result.fold(
      (failure) async => emit(KhatamPlanError(failure.message)),
      (data) async {
        if (data == null) {
          emit(const KhatamPlanEmpty());
        } else {
          emit(
            KhatamPlanLoaded(
              plan: data.overview?.plan ?? data.plan,
              currentSchedule:
                  data.overview?.todaySchedule ?? data.currentSchedule,
              overview: data.overview,
            ),
          );
        }
      },
    );
  }

  Future<void> _onLoadActivePlanOverview(
    LoadActivePlanOverviewEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    String? planId;
    KhatamPlan? currentPlan;
    KhatamSchedule? currentSchedule;

    if (!event.forceRefresh && state is KhatamPlanLoaded) {
      currentPlan = (state as KhatamPlanLoaded).plan;
      currentSchedule = (state as KhatamPlanLoaded).currentSchedule;
      planId = currentPlan.id;
    }

    if (planId == null || event.forceRefresh) {
      if (state is! KhatamPlanLoaded && state is! KhatamPlanEmpty) {
        emit(const KhatamPlanLoading());
      }
      final activeResult = await _getActivePlan(event.forceRefresh);
      await activeResult.fold(
        (failure) async => emit(KhatamPlanError(failure.message)),
        (data) async {
          if (data == null) {
            emit(const KhatamPlanEmpty());
          } else {
            planId = data.plan.id;
            currentPlan = data.plan;
            currentSchedule = data.currentSchedule;
          }
        },
      );
    }

    if (planId != null && planId!.isNotEmpty) {
      if (state is! KhatamPlanLoaded && state is! KhatamPlanEmpty) {
        emit(const KhatamPlanLoading());
      }
      final overviewResult = await _getPlanOverview(
        GetPlanOverviewParams(planId!, forceRefresh: event.forceRefresh),
      );
      overviewResult.fold((failure) => emit(KhatamPlanError(failure.message)), (
        overview,
      ) {
        emit(
          KhatamPlanLoaded(
            plan: overview.plan ?? currentPlan!,
            currentSchedule: overview.todaySchedule ?? currentSchedule,
            overview: overview,
          ),
        );
      });
    }
  }

  Future<void> _onLoadPlanOverview(
    LoadPlanOverviewEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    if (state is! KhatamPlanLoaded) {
      emit(const KhatamPlanLoading());
    }
    final result = await _getPlanOverview(GetPlanOverviewParams(event.planId));

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (
      overview,
    ) {
      if (overview.plan == null) {
        emit(const KhatamPlanEmpty());
      } else {
        emit(
          KhatamPlanLoaded(
            plan: overview.plan!,
            currentSchedule: overview.todaySchedule,
            overview: overview,
          ),
        );
      }
    });
  }

  void _onApplyScheduleCompleted(
    ApplyScheduleCompletedEvent event,
    Emitter<KhatamPlanState> emit,
  ) {
    if (state is! KhatamPlanLoaded) return;

    final currentState = state as KhatamPlanLoaded;
    final r = event.result;

    final updatedSchedules =
        currentState.overview?.schedules.map((s) {
          if (s.id == r.scheduleId) {
            return s.copyWith(status: r.status);
          }
          return s;
        }).toList() ??
        [];

    final updatedTodaySchedule =
        (currentState.currentSchedule?.id == r.scheduleId)
        ? currentState.currentSchedule?.copyWith(status: r.status)
        : currentState.currentSchedule;

    final updatedPlan = currentState.plan.copyWith(
      status: r.isPlanCompleted ? 'completed' : currentState.plan.status,
    );

    final updatedConsistency =
        currentState.overview?.consistency.map((c) {
          if (c.status == 'today' || c.status == 'pending') {
            return KhatamConsistencyDay(date: c.date, status: 'completed');
          }
          return c;
        }).toList() ??
        [];

    final updatedOverview = currentState.overview?.copyWith(
      plan: updatedPlan,
      todaySchedule: updatedTodaySchedule,
      schedules: updatedSchedules,
      consistency: updatedConsistency,
      totalDays: r.progress.totalDays,
      completedDays: r.progress.exactDaysDone,
      exactDaysDone: r.progress.exactDaysDone,
      remainingDays: r.progress.daysRemaining,
      currentDay: r.progress.dayNumber,
      progressPercentage: r.progress.percentCompleted,
      streakDays: r.progress.streak,
      status: r.isPlanCompleted ? 'completed' : currentState.overview?.status,
    );

    emit(
      KhatamPlanLoaded(
        plan: updatedPlan,
        currentSchedule: updatedTodaySchedule,
        overview: updatedOverview,
      ),
    );
  }

  Future<void> _onCreateNewPlan(
    CreateNewKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _createPlan(event.params);

    result.fold(
      (failure) => emit(KhatamPlanError(failure.message)),
      (data) => emit(
        KhatamPlanLoaded(
          plan: data.plan,
          currentSchedule: data.schedules.isNotEmpty
              ? data.schedules.first
              : null,
        ),
      ),
    );
  }

  Future<void> _onRegeneratePlan(
    RegenerateKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _regeneratePlan(
      RegeneratePlanParams(planId: event.planId, targetDate: event.targetDate),
    );

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (plan) {});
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
