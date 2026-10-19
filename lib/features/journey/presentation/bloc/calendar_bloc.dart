import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/get_calendar_use_cases.dart';
import 'calendar_event.dart';
import 'calendar_state.dart';

@injectable
class CalendarBloc extends Bloc<CalendarEvent, CalendarState> {
  final GetCalendarMonthUseCase _getMonth;
  final GetCalendarWeekUseCase _getWeek;
  final GetCalendarDayUseCase _getDay;

  CalendarBloc(this._getMonth, this._getWeek, this._getDay)
    : super(const CalendarInitial()) {
    on<LoadCalendarMonthEvent>(_onLoadMonth);
    on<LoadCalendarWeekEvent>(_onLoadWeek);
    on<LoadCalendarDayEvent>(_onLoadDay);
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
      (failure) => emit(CalendarFailure(failure.message)),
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
      (failure) => emit(CalendarFailure(failure.message)),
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
      (failure) => emit(CalendarFailure(failure.message)),
      (data) => emit(CalendarDayLoaded(data: data)),
    );
  }
}
