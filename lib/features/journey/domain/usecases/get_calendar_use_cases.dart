import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/calendar_month.dart';
import '../repositories/calendar_repository.dart';

class GetCalendarMonthParams extends Equatable {
  final String? month;
  final String? from;
  final String? to;

  const GetCalendarMonthParams({this.month, this.from, this.to});

  @override
  List<Object?> get props => [month, from, to];
}

@injectable
class GetCalendarMonthUseCase
    extends UseCase<CalendarMonth, GetCalendarMonthParams> {
  final CalendarRepository _repository;

  const GetCalendarMonthUseCase(this._repository);

  @override
  Future<CalendarMonth> processCall(GetCalendarMonthParams params) {
    return _repository.getMonth(
      month: params.month,
      from: params.from,
      to: params.to,
    );
  }
}

class GetCalendarWeekParams extends Equatable {
  final String? date;
  final int? weekOffset;

  const GetCalendarWeekParams({this.date, this.weekOffset});

  @override
  List<Object?> get props => [date, weekOffset];
}

@injectable
class GetCalendarWeekUseCase
    extends UseCase<CalendarWeek, GetCalendarWeekParams> {
  final CalendarRepository _repository;

  const GetCalendarWeekUseCase(this._repository);

  @override
  Future<CalendarWeek> processCall(GetCalendarWeekParams params) {
    return _repository.getWeek(
      date: params.date,
      weekOffset: params.weekOffset,
    );
  }
}

class GetCalendarDayParams extends Equatable {
  final String date;

  const GetCalendarDayParams(this.date);

  @override
  List<Object?> get props => [date];
}

@injectable
class GetCalendarDayUseCase extends UseCase<CalendarDay, GetCalendarDayParams> {
  final CalendarRepository _repository;

  const GetCalendarDayUseCase(this._repository);

  @override
  Future<CalendarDay> processCall(GetCalendarDayParams params) {
    return _repository.getDay(params.date);
  }
}
