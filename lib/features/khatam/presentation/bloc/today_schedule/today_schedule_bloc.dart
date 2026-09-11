import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/complete_schedule_use_case.dart';
import '../../../domain/usecases/get_today_schedule_use_case.dart';
import 'today_schedule_event.dart';
import 'today_schedule_state.dart';

@injectable
class TodayScheduleBloc extends Bloc<TodayScheduleEvent, TodayScheduleState> {
  final GetTodayScheduleUseCase _getTodaySchedule;
  final CompleteScheduleUseCase _completeSchedule;

  TodayScheduleBloc(this._getTodaySchedule, this._completeSchedule)
    : super(const TodayScheduleInitial()) {
    on<LoadTodayScheduleEvent>(_onLoadTodaySchedule);
    on<CompleteTodayScheduleEvent>(_onCompleteTodaySchedule);
  }

  Future<void> _onLoadTodaySchedule(
    LoadTodayScheduleEvent event,
    Emitter<TodayScheduleState> emit,
  ) async {
    emit(const TodayScheduleLoading());
    final result = await _getTodaySchedule(const NoParams());

    result.fold(
      (failure) => emit(TodayScheduleError(failure.message)),
      (schedule) => emit(TodayScheduleLoaded(schedule)),
    );
  }

  Future<void> _onCompleteTodaySchedule(
    CompleteTodayScheduleEvent event,
    Emitter<TodayScheduleState> emit,
  ) async {
    emit(const TodayScheduleLoading());
    final result = await _completeSchedule(event.params);

    result.fold((failure) => emit(TodayScheduleError(failure.message)), (_) {
      emit(const TodayScheduleCompleteSuccess());
      add(const LoadTodayScheduleEvent());
    });
  }
}
