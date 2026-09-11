import '../entities/prayer_schedule.dart';

abstract class PrayerTimeRepository {
  Future<PrayerSchedule> getPrayerSchedule();
}
