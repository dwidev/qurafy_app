import '../../domain/entities/calendar_month.dart';

abstract class CalendarRepository {
  Future<CalendarMonth> getMonth({String? month, String? from, String? to});
  Future<CalendarWeek> getWeek({String? date, int? weekOffset});
  Future<CalendarDay> getDay(String date);
}
