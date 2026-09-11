import '../../domain/entities/prayer_schedule.dart';

class PrayerScheduleModel extends PrayerSchedule {
  const PrayerScheduleModel({
    required super.locationName,
    required super.subuh,
    required super.terbit,
    required super.dzuhur,
    required super.ashar,
    required super.maghrib,
    required super.isya,
    required super.nextPrayer,
    required super.nextPrayerName,
    required super.nextPrayerTime,
    required super.timeRemainingToNext,
  });

  factory PrayerScheduleModel.fromEntity(PrayerSchedule schedule) {
    return PrayerScheduleModel(
      locationName: schedule.locationName,
      subuh: schedule.subuh,
      terbit: schedule.terbit,
      dzuhur: schedule.dzuhur,
      ashar: schedule.ashar,
      maghrib: schedule.maghrib,
      isya: schedule.isya,
      nextPrayer: schedule.nextPrayer,
      nextPrayerName: schedule.nextPrayerName,
      nextPrayerTime: schedule.nextPrayerTime,
      timeRemainingToNext: schedule.timeRemainingToNext,
    );
  }
}
