import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/localization/localized_copy.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/complete_schedule_use_case.dart';
import '../../../domain/usecases/create_reading_session_use_case.dart';
import '../../../domain/usecases/get_today_schedule_use_case.dart';
import '../../utils/khatam_error_message.dart';
import 'today_schedule_event.dart';
import 'today_schedule_state.dart';

@injectable
class TodayScheduleBloc extends Bloc<TodayScheduleEvent, TodayScheduleState> {
  final GetTodayScheduleUseCase _getTodaySchedule;
  final CompleteScheduleUseCase _completeSchedule;
  final CreateReadingSessionUseCase _createReadingSession;

  TodayScheduleBloc(
    this._getTodaySchedule,
    this._completeSchedule,
    this._createReadingSession,
  ) : super(const TodayScheduleInitial()) {
    on<LoadTodayScheduleEvent>(_onLoadTodaySchedule);
    on<CompleteTodayScheduleEvent>(_onCompleteTodaySchedule);
    on<SaveReadingSessionEvent>(_onSaveReadingSession);
  }

  Future<void> _onLoadTodaySchedule(
    LoadTodayScheduleEvent event,
    Emitter<TodayScheduleState> emit,
  ) async {
    emit(const TodayScheduleLoading());
    final result = await _getTodaySchedule(const NoParams());
    final l10n = await localizationsFor(event.language);

    result.fold(
      (failure) =>
          emit(TodayScheduleError(localizeKhatamFailure(l10n, failure))),
      (schedule) => emit(TodayScheduleLoaded(schedule)),
    );
  }

  Future<void> _onCompleteTodaySchedule(
    CompleteTodayScheduleEvent event,
    Emitter<TodayScheduleState> emit,
  ) async {
    emit(const TodayScheduleLoading());
    final result = await _completeSchedule(event.params);
    final l10n = await localizationsFor(event.language);

    result.fold(
      (failure) =>
          emit(TodayScheduleError(localizeKhatamFailure(l10n, failure))),
      (data) => emit(TodayScheduleCompleteSuccess(data)),
    );
  }

  Future<void> _onSaveReadingSession(
    SaveReadingSessionEvent event,
    Emitter<TodayScheduleState> emit,
  ) async {
    emit(const TodayScheduleSaving());
    final result = await _createReadingSession(event.params);
    final l10n = await localizationsFor(event.language);
    result.fold(
      (failure) => emit(
        TodayScheduleSessionSaveError(localizeKhatamFailure(l10n, failure)),
      ),
      (session) => emit(TodayScheduleSessionSaved(session)),
    );
  }
}
