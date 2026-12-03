import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_milestones_use_case.dart';
import 'milestone_state.dart';

@injectable
class MilestoneCubit extends Cubit<MilestoneState> {
  final GetMilestonesUseCase _getMilestones;

  MilestoneCubit(this._getMilestones) : super(const MilestoneInitial());

  Future<void> load() async {
    emit(const MilestoneLoading());
    final result = await _getMilestones(const NoParams());
    result.fold(
      (failure) => emit(MilestoneError(failure.message, code: failure.code)),
      (progress) => emit(MilestoneLoaded(progress)),
    );
  }
}
