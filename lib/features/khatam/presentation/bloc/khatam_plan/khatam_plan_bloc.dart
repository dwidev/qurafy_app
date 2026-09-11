import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/khatam_plan.dart';
import '../../../domain/entities/khatam_schedule.dart';
import '../../../domain/usecases/cancel_plan_use_case.dart';
import '../../../domain/usecases/create_khatam_plan_use_case.dart';
import '../../../domain/usecases/get_active_khatam_plan_use_case.dart';
import '../../../domain/usecases/get_plan_overview_use_case.dart';
import '../../../domain/usecases/regenerate_plan_use_case.dart';
import 'khatam_plan_event.dart';
import 'khatam_plan_state.dart';

@injectable
class KhatamPlanBloc extends Bloc<KhatamPlanEvent, KhatamPlanState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;
  final GetPlanOverviewUseCase _getPlanOverview;
  final CreateKhatamPlanUseCase _createPlan;
  final RegeneratePlanUseCase _regeneratePlan;
  final CancelPlanUseCase _cancelPlan;

  KhatamPlanBloc(
    this._getActivePlan,
    this._getPlanOverview,
    this._createPlan,
    this._regeneratePlan,
    this._cancelPlan,
  ) : super(const KhatamPlanInitial()) {
    on<LoadActiveKhatamPlanEvent>(_onLoadActivePlan);
    on<LoadActivePlanOverviewEvent>(_onLoadActivePlanOverview);
    on<LoadPlanOverviewEvent>(_onLoadPlanOverview);
    on<CreateNewKhatamPlanEvent>(_onCreateNewPlan);
    on<RegenerateKhatamPlanEvent>(_onRegeneratePlan);
    on<CancelKhatamPlanEvent>(_onCancelPlan);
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

    if (planId == null) {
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
    final result = await _getPlanOverview(
      GetPlanOverviewParams(event.planId, forceRefresh: event.forceRefresh),
    );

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

  Future<void> _onCreateNewPlan(
    CreateNewKhatamPlanEvent event,
    Emitter<KhatamPlanState> emit,
  ) async {
    emit(const KhatamPlanLoading());
    final result = await _createPlan(event.params);

    await result.fold(
      (failure) async => emit(KhatamPlanError(failure.message)),
      (data) async {
        final overviewResult = await _getPlanOverview(
          GetPlanOverviewParams(data.plan.id, forceRefresh: true),
        );
        overviewResult.fold(
          (_) => emit(
            KhatamPlanLoaded(
              plan: data.plan,
              currentSchedule: data.schedules.isNotEmpty
                  ? data.schedules.first
                  : null,
            ),
          ),
          (overview) => emit(
            KhatamPlanLoaded(
              plan: overview.plan ?? data.plan,
              currentSchedule:
                  overview.todaySchedule ??
                  (data.schedules.isNotEmpty ? data.schedules.first : null),
              overview: overview,
            ),
          ),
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
      RegeneratePlanParams(planId: event.planId, targetDate: event.targetDate),
    );

    result.fold((failure) => emit(KhatamPlanError(failure.message)), (plan) {
      add(LoadPlanOverviewEvent(plan.id));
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
