import '../entities/prayer_schedule.dart';

abstract class PrayerTimeRepository {
  Future<PrayerSchedule> getPrayerSchedule();

  Future<List<PrayerSchedule>> getPrayerWeekSchedule({int days = 7});
}
