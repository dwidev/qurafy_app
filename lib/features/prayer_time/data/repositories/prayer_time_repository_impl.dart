import 'package:injectable/injectable.dart';

import '../../domain/entities/prayer_schedule.dart';
import '../../domain/repositories/prayer_time_repository.dart';
import '../../domain/services/prayer_widget_data_service.dart';
import '../datasources/prayer_time_local_data_source.dart';

@LazySingleton(as: PrayerTimeRepository)
class PrayerTimeRepositoryImpl implements PrayerTimeRepository {
  final PrayerTimeLocalDataSource _localDataSource;
  final PrayerWidgetDataService _widgetData;

  PrayerTimeRepositoryImpl(this._localDataSource, this._widgetData);

  PrayerSchedule? _todaySchedule;
  Future<PrayerSchedule>? _inFlight;

  /// Cache hanya berlaku untuk hari yang sama agar jadwal kemarin tidak
  /// dipakai setelah tengah malam.
  @override
  PrayerSchedule? get cachedSchedule {
    final cached = _todaySchedule;
    if (cached == null) return null;
    final now = DateTime.now();
    final day = cached.subuh;
    final sameDay =
        day.year == now.year && day.month == now.month && day.day == now.day;
    return sameDay ? cached : null;
  }

  /// Widget butuh tujuh hari sekaligus; jadwal hari ini adalah hari pertama,
  /// jadi keduanya dihitung sekali lalu snapshot ditulis sebelum dikembalikan.
  /// Pemanggil yang datang bersamaan menunggu perhitungan yang sama.
  @override
  Future<PrayerSchedule> getPrayerSchedule() {
    return _inFlight ??= _loadToday().whenComplete(() => _inFlight = null);
  }

  Future<PrayerSchedule> _loadToday() async {
    final week = await getPrayerWeekSchedule(days: 7);
    await _widgetData.updateWeek(week);
    _todaySchedule = week.first;
    return week.first;
  }

  @override
  Future<List<PrayerSchedule>> getPrayerWeekSchedule({int days = 7}) {
    return _localDataSource.calculateWeekSchedule(days: days);
  }
}
