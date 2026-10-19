import 'package:equatable/equatable.dart';

abstract class CalendarEvent extends Equatable {
  const CalendarEvent();

  @override
  List<Object?> get props => [];
}

/// Muat bulan kalender (atau rentang `from`…`to`).
class LoadCalendarMonthEvent extends CalendarEvent {
  final String? month;
  final String? from;
  final String? to;

  const LoadCalendarMonthEvent({this.month, this.from, this.to});

  @override
  List<Object?> get props => [month, from, to];
}

/// Muat strip mingguan.
class LoadCalendarWeekEvent extends CalendarEvent {
  final String? date;
  final int? weekOffset;

  const LoadCalendarWeekEvent({this.date, this.weekOffset});

  @override
  List<Object?> get props => [date, weekOffset];
}

/// Muat agenda harian untuk satu tanggal.
class LoadCalendarDayEvent extends CalendarEvent {
  final String date;

  const LoadCalendarDayEvent(this.date);

  @override
  List<Object?> get props => [date];
}
