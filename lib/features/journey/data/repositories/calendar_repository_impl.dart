import 'package:injectable/injectable.dart';

import '../../domain/entities/calendar_month.dart';
import '../../domain/repositories/calendar_repository.dart';
import '../datasources/calendar_remote_data_source.dart';

@LazySingleton(as: CalendarRepository)
class CalendarRepositoryImpl implements CalendarRepository {
  final CalendarRemoteDataSource _remoteDataSource;

  CalendarRepositoryImpl(this._remoteDataSource);

  @override
  Future<CalendarMonth> getMonth({String? month, String? from, String? to}) {
    return _remoteDataSource.getMonth(month: month, from: from, to: to);
  }

  @override
  Future<CalendarWeek> getWeek({String? date, int? weekOffset}) {
    return _remoteDataSource.getWeek(date: date, weekOffset: weekOffset);
  }

  @override
  Future<CalendarDay> getDay(String date) {
    return _remoteDataSource.getDay(date);
  }
}
