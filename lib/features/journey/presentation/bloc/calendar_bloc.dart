import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../habit_tracker/domain/usecases/set_habit_entry_use_case.dart';
import '../../domain/usecases/get_calendar_use_cases.dart';
import 'calendar_event.dart';
import 'calendar_state.dart';

@injectable
class CalendarBloc extends Bloc<CalendarEvent, CalendarState> {
  final GetCalendarMonthUseCase _getMonth;
  final GetCalendarWeekUseCase _getWeek;
  final GetCalendarDayUseCase _getDay;
  final SetHabitEntryUseCase _setHabitEntry;

  CalendarBloc(this._getMonth, this._getWeek, this._getDay, this._setHabitEntry)
    : super(const CalendarInitial()) {
    on<LoadCalendarMonthEvent>(_onLoadMonth);
    on<LoadCalendarWeekEvent>(_onLoadWeek);
    on<LoadCalendarDayEvent>(_onLoadDay);
    on<ToggleCalendarHabitEvent>(_onToggleHabit);
  }

  Future<void> _onLoadMonth(
    LoadCalendarMonthEvent event,
    Emitter<CalendarState> emit,
  ) async {
    emit(const CalendarLoading());

    final result = await _getMonth(
      GetCalendarMonthParams(
        month: event.month,
        from: event.from,
        to: event.to,
      ),
    );

    result.fold(
      (failure) => emit(CalendarFailure(failure.message, code: failure.code)),
      (data) => emit(CalendarMonthLoaded(data: data)),
    );
  }

  Future<void> _onLoadWeek(
    LoadCalendarWeekEvent event,
    Emitter<CalendarState> emit,
  ) async {
    emit(const CalendarLoading());

    final result = await _getWeek(
      GetCalendarWeekParams(date: event.date, weekOffset: event.weekOffset),
    );

    result.fold(
      (failure) => emit(CalendarFailure(failure.message, code: failure.code)),
      (data) => emit(CalendarWeekLoaded(data: data)),
    );
  }

  Future<void> _onLoadDay(
    LoadCalendarDayEvent event,
    Emitter<CalendarState> emit,
  ) async {
    emit(const CalendarLoading());

    final result = await _getDay(GetCalendarDayParams(event.date));

    result.fold(
      (failure) => emit(CalendarFailure(failure.message, code: failure.code)),
      (data) => emit(CalendarDayLoaded(data: data)),
    );
  }

  Future<void> _onToggleHabit(
    ToggleCalendarHabitEvent event,
    Emitter<CalendarState> emit,
  ) async {
    final result = await _setHabitEntry(
      SetHabitEntryParams(
        habitId: event.habitId,
        date: event.date,
        value: event.value,
      ),
    );

    result.fold(
      (failure) => emit(
        CalendarHabitToggleFailed(
          message: failure.message,
          code: failure.code,
          habitId: event.habitId,
          date: event.date,
        ),
      ),
      (entry) => emit(
        CalendarHabitToggled(
          habitId: entry.id,
          date: DateTime.tryParse(entry.date) ?? event.date,
          value: entry.value,
        ),
      ),
    );
  }
}
