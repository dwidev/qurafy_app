import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';
import '../../domain/entities/prayer_schedule.dart';
import '../../domain/repositories/prayer_time_repository.dart';
import '../../domain/services/prayer_widget_data_service.dart';
import '../datasources/prayer_time_local_data_source.dart';

@LazySingleton(as: PrayerTimeRepository)
class PrayerTimeRepositoryImpl implements PrayerTimeRepository {
  /// Key memuat tanggal, jadi jadwal kemarin tidak pernah terbaca hari ini.
  /// TTL cukup panjang untuk menutup satu hari penuh.
  static const Duration _cacheTtl = Duration(hours: 24);

  final PrayerTimeLocalDataSource _localDataSource;
  final PrayerWidgetDataService _widgetData;
  final QurafyInMemoryCacheManager _cache;

  PrayerTimeRepositoryImpl(
    this._localDataSource,
    this._widgetData,
    this._cache,
  );

  @override
  PrayerSchedule? get cachedSchedule {
    return _cache.get<PrayerSchedule>(_key);
  }

  /// Widget butuh tujuh hari sekaligus; jadwal hari ini adalah hari pertama,
  /// jadi keduanya dihitung sekali lalu snapshot ditulis sebelum dikembalikan.
  /// Selalu menghitung ulang agar posisi baru terdeteksi; `ignoreCache` hanya
  /// menggabungkan pemanggil yang datang bersamaan.
  @override
  Future<PrayerSchedule> getPrayerSchedule() {
    return _cache.getOrLoad<PrayerSchedule>(
      _key,
      _loadToday,
      ttl: _cacheTtl,
      ignoreCache: true,
    );
  }

  Future<PrayerSchedule> _loadToday() async {
    final week = await getPrayerWeekSchedule(days: 7);
    await _widgetData.updateWeek(week);
    return week.first;
  }

  @override
  Future<List<PrayerSchedule>> getPrayerWeekSchedule({int days = 7}) {
    return _localDataSource.calculateWeekSchedule(days: days);
  }

  String get _key {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return 'prayer:schedule:${now.year}-$month-$day';
  }
}
