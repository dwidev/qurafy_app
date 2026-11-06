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

/// Tandai/batalkan satu habit dari agenda kalender.
///
/// [value] adalah nilai absolut (`PUT /habits/:id/entries/:date` §12.4): `0`
/// membatalkan, selain itu mengisi sampai nilai itu.
class ToggleCalendarHabitEvent extends CalendarEvent {
  final String habitId;
  final DateTime date;
  final int value;

  const ToggleCalendarHabitEvent({
    required this.habitId,
    required this.date,
    required this.value,
  });

  @override
  List<Object?> get props => [habitId, date, value];
}
