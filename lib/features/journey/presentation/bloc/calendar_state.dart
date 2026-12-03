import 'package:equatable/equatable.dart';

import '../../domain/entities/calendar_month.dart';

abstract class CalendarState extends Equatable {
  const CalendarState();

  @override
  List<Object?> get props => [];
}

class CalendarInitial extends CalendarState {
  const CalendarInitial();
}

/// Sedang memuat salah satu dari tiga bentuk data (bulan/minggu/hari).
class CalendarLoading extends CalendarState {
  const CalendarLoading();
}

/// Bulan kalender termuat.
class CalendarMonthLoaded extends CalendarState {
  final CalendarMonth data;
  final bool isRefreshing;

  const CalendarMonthLoaded({required this.data, this.isRefreshing = false});

  CalendarMonthLoaded copyWith({CalendarMonth? data, bool? isRefreshing}) {
    return CalendarMonthLoaded(
      data: data ?? this.data,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [data, isRefreshing];
}

/// Strip mingguan termuat.
class CalendarWeekLoaded extends CalendarState {
  final CalendarWeek data;

  const CalendarWeekLoaded({required this.data});

  @override
  List<Object?> get props => [data];
}

/// Agenda harian termuat.
class CalendarDayLoaded extends CalendarState {
  final CalendarDay data;

  const CalendarDayLoaded({required this.data});

  @override
  List<Object?> get props => [data];
}

class CalendarFailure extends CalendarState {
  final String message;
  final String? code;

  const CalendarFailure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}

/// Server sudah mengonfirmasi perubahan satu habit.
///
/// Halaman memakai hasil ini untuk menambal cache bulan/hari/minggu tanpa
/// fetch ulang. [date] adalah tanggal lokal yang dikembalikan server.
class CalendarHabitToggled extends CalendarState {
  final String habitId;
  final DateTime date;
  final int value;

  const CalendarHabitToggled({
    required this.habitId,
    required this.date,
    required this.value,
  });

  @override
  List<Object?> get props => [habitId, date, value];
}

/// Perubahan habit ditolak server/jaringan.
class CalendarHabitToggleFailed extends CalendarState {
  final String message;
  final String? code;
  final String habitId;
  final DateTime date;

  const CalendarHabitToggleFailed({
    required this.message,
    this.code,
    required this.habitId,
    required this.date,
  });

  @override
  List<Object?> get props => [message, code, habitId, date];
}
