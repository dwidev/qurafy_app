import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/cancel_plan_use_case.dart';
import '../../../domain/usecases/create_khatam_plan_use_case.dart';
import '../../../domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../domain/usecases/regenerate_plan_use_case.dart';
import 'khatam_plan_event.dart';
import 'khatam_plan_state.dart';

@injectable
class KhatamPlanBloc extends Bloc<KhatamPlanEvent, KhatamPlanState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;
  final CreateKhatamPlanUseCase _createPlan;
  final RegeneratePlanUseCase _regeneratePlan;
  final CancelPlanUseCase _cancelPlan;

  KhatamPlanBloc(
    this._getActivePlan,
    this._createPlan,
    this._regeneratePlan,
    this._cancelPlan,
  ) : super(const KhatamPlanInitial()) {
    on<LoadActiveKhatamPlanEvent>(_onLoadActivePlan);
    on<CreateNewKhatamPlanEvent>(_onCreateNewPlan);
    on<RegenerateKhatamPlanEvent>(_onRegeneratePlan);
    on<CancelKhatamPlanEvent>(_onCancelPlan);
  }

  Future<void> _onLoadActivePlan(
    LoadActiveKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _getActivePlan(const NoParams());

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (data) {
      if (data == null) {
        emit(const KhatamPlanEmpty());
      } else {
        emit(
          KhatamPlanLoaded(
            plan: data.plan,
            currentSchedule: data.currentSchedule,
            overview: data.overview,
          ),
        );
      }
    });
  }

  Future<void> _onCreateNewPlan(
    CreateNewKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _createPlan(event.params);

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (data) {
      emit(
        KhatamPlanLoaded(
          plan: data.plan,
          currentSchedule: data.schedules.isNotEmpty
              ? data.schedules.first
              : null,
        ),
      );
    });
  }

  Future<void> _onRegeneratePlan(
    RegenerateKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _regeneratePlan(
      RegeneratePlanParams(planId: event.planId, targetDate: event.targetDate),
    );

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (plan) {
      add(const LoadActiveKhatamPlanEvent());
    });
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
