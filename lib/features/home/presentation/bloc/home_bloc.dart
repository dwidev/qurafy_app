import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_updated_use_case.dart';
import '../../../khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import 'home_event.dart';
import 'home_state.dart';

@injectable
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;
  final WatchScheduleCompletedUseCase _watchScheduleCompleted;
  final WatchPlanCancelledUseCase _watchPlanCancelled;
  final WatchPlanUpdatedUseCase _watchPlanUpdated;

  StreamSubscription? _scheduleSubscription;
  StreamSubscription? _planCancelledSubscription;
  StreamSubscription? _planUpdatedSubscription;

  HomeBloc(
    this._getActivePlan,
    this._watchScheduleCompleted,
    this._watchPlanCancelled,
    this._watchPlanUpdated,
  ) : super(const HomeInitial()) {
    on<LoadHomeDataEvent>(_onLoadHomeData);
    on<ApplyHomeScheduleCompletedEvent>(_onApplyHomeScheduleCompleted);
    on<HomePlanCancelledEvent>(_onHomePlanCancelled);

    _scheduleSubscription = _watchScheduleCompleted().listen((result) {
      add(ApplyHomeScheduleCompletedEvent(result));
    });

    _planCancelledSubscription = _watchPlanCancelled().listen((_) {
      add(const HomePlanCancelledEvent());
    });

    _planUpdatedSubscription = _watchPlanUpdated().listen((_) {
      add(const LoadHomeDataEvent(forceRefresh: false));
    });
  }

  @override
  Future<void> close() {
    _scheduleSubscription?.cancel();
    _planCancelledSubscription?.cancel();
    _planUpdatedSubscription?.cancel();
    return super.close();
  }

  void _onHomePlanCancelled(
    HomePlanCancelledEvent event,
    Emitter<HomeState> emit,
  ) {
    emit(const HomeEmpty());
  }

  Future<void> _onLoadHomeData(
    LoadHomeDataEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state is! HomeLoaded && state is! HomeEmpty) {
      emit(const HomeLoading());
    }

    final result = await _getActivePlan(event.forceRefresh);

    result.fold((failure) => emit(HomeError(failure.message)), (data) {
      if (data == null) {
        emit(const HomeEmpty());
      } else {
        emit(
          HomeLoaded(
            plan: data.overview?.plan ?? data.plan,
            currentSchedule:
                data.overview?.todaySchedule ?? data.currentSchedule,
            overview: data.overview,
          ),
        );
      }
    });
  }

  void _onApplyHomeScheduleCompleted(
    ApplyHomeScheduleCompletedEvent event,
    Emitter<HomeState> emit,
  ) {
    if (state is! HomeLoaded) return;

    final currentState = state as HomeLoaded;
    final r = event.result;

    final updatedSchedule = (currentState.currentSchedule?.id == r.scheduleId)
        ? currentState.currentSchedule?.copyWith(status: r.status)
        : currentState.currentSchedule;

    final updatedPlan = currentState.plan.copyWith(
      status: r.isPlanCompleted ? 'completed' : currentState.plan.status,
    );

    final updatedOverview = currentState.overview?.copyWith(
      plan: updatedPlan,
      todaySchedule: updatedSchedule,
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
      HomeLoaded(
        plan: updatedPlan,
        currentSchedule: updatedSchedule,
        overview: updatedOverview,
      ),
    );
  }
}
