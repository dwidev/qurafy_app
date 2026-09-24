import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import '../../../khatam/domain/usecases/watch_plan_updated_use_case.dart';
import '../../../khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import '../../../khatam/domain/usecases/watch_session_created_use_case.dart';
import '../../../khatam/domain/entities/khatam_schedule.dart';
import 'home_event.dart';
import 'home_state.dart';

@injectable
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;
  final WatchScheduleCompletedUseCase _watchScheduleCompleted;
  final WatchPlanCancelledUseCase _watchPlanCancelled;
  final WatchPlanUpdatedUseCase _watchPlanUpdated;
  final WatchSessionCreatedUseCase _watchSessionCreated;

  StreamSubscription? _scheduleSubscription;
  StreamSubscription? _planCancelledSubscription;
  StreamSubscription? _planUpdatedSubscription;
  StreamSubscription? _sessionCreatedSubscription;

  HomeBloc(
    this._getActivePlan,
    this._watchScheduleCompleted,
    this._watchPlanCancelled,
    this._watchPlanUpdated,
    this._watchSessionCreated,
  ) : super(const HomeInitial()) {
    on<LoadHomeDataEvent>(_onLoadHomeData);
    on<ApplyHomeScheduleCompletedEvent>(_onApplyHomeScheduleCompleted);
    on<HomePlanCancelledEvent>(_onHomePlanCancelled);
    on<ApplyHomeSessionCreatedEvent>(_onApplyHomeSessionCreated);

    _scheduleSubscription = _watchScheduleCompleted().listen((result) {
      add(const LoadHomeDataEvent(forceRefresh: true));
    });

    _planCancelledSubscription = _watchPlanCancelled().listen((_) {
      add(const HomePlanCancelledEvent());
    });

    _planUpdatedSubscription = _watchPlanUpdated().listen((_) {
      add(const LoadHomeDataEvent(forceRefresh: false));
    });

    _sessionCreatedSubscription = _watchSessionCreated().listen((session) {
      add(ApplyHomeSessionCreatedEvent(session));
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

  void _onApplyHomeSessionCreated(
    ApplyHomeSessionCreatedEvent event,
    Emitter<HomeState> emit,
  ) {
    if (state is! HomeLoaded) return;

    final currentState = state as HomeLoaded;
    final currentSched = currentState.currentSchedule;
    if (currentSched == null || currentSched.id != event.session.scheduleId) {
      return;
    }

    final updatedSchedule = currentSched.applyReadingSession(event.session);

    emit(
      HomeLoaded(
        plan: currentState.plan,
        currentSchedule: updatedSchedule,
        progress: currentState.progress,
      ),
    );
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
            plan: data.plan,
            currentSchedule: data.currentSchedule,
            progress: data.progress,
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
        ? currentState.currentSchedule?.applyScheduleCompleted(r)
        : currentState.currentSchedule;

    final updatedPlan = currentState.plan.copyWith(
      status: r.isPlanCompleted ? 'upcoming' : currentState.plan.status,
    );

    emit(
      HomeLoaded(
        plan: updatedPlan,
        currentSchedule: updatedSchedule,
        progress: r.progress,
      ),
    );
  }
}
