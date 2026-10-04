import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repositories/weekly_recap_repository.dart';
import '../../domain/usecases/get_weekly_recap_use_case.dart';
import '../weekly_recap_dummy_data.dart';
import 'weekly_recap_state.dart';

const String weeklyRecapProRequiredCode = 'WEEKLY_RECAP_PRO_REQUIRED';

@injectable
class WeeklyRecapCubit extends Cubit<WeeklyRecapState> {
  final GetWeeklyRecapUseCase _getWeeklyRecap;
  final WeeklyRecapRepository _repository;

  WeeklyRecapCubit(this._getWeeklyRecap, this._repository)
    : super(WeeklyRecapInitial());

  Future<void> load({required String weekStart}) async {
    if (kWeeklyRecapUseDummyData) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      emit(
        kWeeklyRecapDummyData.isEmpty
            ? WeeklyRecapEmpty(kWeeklyRecapDummyData)
            : WeeklyRecapLoaded(kWeeklyRecapDummyData),
      );
      return;
    }

    emit(WeeklyRecapLoading());

    final result = await _getWeeklyRecap(
      GetWeeklyRecapParams(weekStart: weekStart),
    );

    result.fold(
      (failure) => emit(WeeklyRecapError(failure.message, code: failure.code)),
      (recap) => emit(
        recap.isEmpty ? WeeklyRecapEmpty(recap) : WeeklyRecapLoaded(recap),
      ),
    );
  }

  Future<void> dismiss(String weekStart) async {
    await _repository.markDismissed(weekStart);
    emit(WeeklyRecapDismissed(weekStart));
  }

  Future<bool> isDismissed(String weekStart) {
    return _repository.isDismissed(weekStart);
  }
}
