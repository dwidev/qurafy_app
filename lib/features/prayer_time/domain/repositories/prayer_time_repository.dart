import '../entities/prayer_schedule.dart';

abstract class PrayerTimeRepository {
  /// Jadwal hari ini yang sudah dihitung sebelumnya, `null` bila belum ada
  /// atau cache berasal dari hari lain.
  PrayerSchedule? get cachedSchedule;

  Future<PrayerSchedule> getPrayerSchedule();

  Future<List<PrayerSchedule>> getPrayerWeekSchedule({int days = 7});
}
