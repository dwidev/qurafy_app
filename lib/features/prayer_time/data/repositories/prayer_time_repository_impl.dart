import 'package:injectable/injectable.dart';

import '../../domain/entities/prayer_schedule.dart';
import '../../domain/repositories/prayer_time_repository.dart';
import '../../domain/services/prayer_widget_data_service.dart';
import '../datasources/prayer_time_local_data_source.dart';

@LazySingleton(as: PrayerTimeRepository)
class PrayerTimeRepositoryImpl implements PrayerTimeRepository {
  final PrayerTimeLocalDataSource _localDataSource;
  final PrayerWidgetDataService _widgetData;

  const PrayerTimeRepositoryImpl(this._localDataSource, this._widgetData);

  /// Widget butuh tujuh hari sekaligus; jadwal hari ini adalah hari pertama,
  /// jadi keduanya dihitung sekali lalu snapshot ditulis sebelum dikembalikan.
  @override
  Future<PrayerSchedule> getPrayerSchedule() async {
    final week = await getPrayerWeekSchedule();
    await _widgetData.updateWeek(week);
    return week.first;
  }

  @override
  Future<List<PrayerSchedule>> getPrayerWeekSchedule({int days = 7}) {
    return _localDataSource.calculateWeekSchedule(days: days);
  }
}
