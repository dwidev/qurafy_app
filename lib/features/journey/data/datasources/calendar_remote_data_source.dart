import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/calendar_day_model.dart';
import '../models/calendar_month_model.dart';
import '../models/calendar_week_model.dart';

abstract class CalendarRemoteDataSource {
  /// `GET /api/v1/calendar` — kalender bulanan (atau rentang `from`…`to`).
  ///
  /// [month] `YYYY-MM` atau [from]/[to] `YYYY-MM-DD`. Bila [from]/[to] dikirim,
  /// [month] diabaikan server.
  Future<CalendarMonthModel> getMonth({
    String? month,
    String? from,
    String? to,
  });

  /// `GET /api/v1/calendar/week` — strip mingguan (tepat 7 hari).
  Future<CalendarWeekModel> getWeek({String? date, int? weekOffset});

  /// `GET /api/v1/calendar/day` — agenda harian.
  Future<CalendarDayModel> getDay(String date);
}

@LazySingleton(as: CalendarRemoteDataSource)
class CalendarRemoteDataSourceImpl implements CalendarRemoteDataSource {
  final DioClient _dioClient;

  CalendarRemoteDataSourceImpl(this._dioClient);

  @override
  Future<CalendarMonthModel> getMonth({
    String? month,
    String? from,
    String? to,
  }) async {
    final queryParams = <String, dynamic>{};
    if (month != null) queryParams['month'] = month;
    if (from != null) queryParams['from'] = from;
    if (to != null) queryParams['to'] = to;

    final response = await _dioClient.get(
      ApiEndpoints.calendar,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return CalendarMonthModel.fromJson(data);
  }

  @override
  Future<CalendarWeekModel> getWeek({String? date, int? weekOffset}) async {
    final queryParams = <String, dynamic>{};
    if (date != null) queryParams['date'] = date;
    if (weekOffset != null) queryParams['weekOffset'] = weekOffset;

    final response = await _dioClient.get(
      ApiEndpoints.calendarWeek,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return CalendarWeekModel.fromJson(data);
  }

  @override
  Future<CalendarDayModel> getDay(String date) async {
    final response = await _dioClient.get(
      ApiEndpoints.calendarDay,
      queryParameters: {'date': date},
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return CalendarDayModel.fromJson(data);
  }
}
