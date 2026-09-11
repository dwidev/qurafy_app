import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import 'home_event.dart';
import 'home_state.dart';

@injectable
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetActiveKhatamPlanUseCase _getActivePlan;

  HomeBloc(this._getActivePlan) : super(const HomeInitial()) {
    on<LoadHomeDataEvent>(_onLoadHomeData);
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
}
