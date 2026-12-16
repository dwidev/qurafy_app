import '../entities/adhan_settings.dart';
import '../entities/prayer_alarm.dart';
import '../entities/prayer_schedule.dart';

/// Menyusun daftar alarm dari jadwal sholat dan preferensi pengguna.
///
/// Murni Dart tanpa Flutter: seluruh keputusan jam, id, dan penyaringan waktu
/// bisa diuji tanpa perangkat. Daftar hasil selalu urut waktu dan hanya berisi
/// alarm yang belum lewat.
class PrayerAlarmPlanner {
  const PrayerAlarmPlanner._();

  /// Blok id notifikasi milik fitur ini. Pengingat khatam memakai 1000+, dan
  /// notifikasi push sistem memakai hash, jadi 7000–7199 aman.
  static const int firstNotificationId = 7000;
  static const int lastNotificationId = 7199;

  /// Batas jendela penjadwalan. iOS hanya menyimpan 64 notifikasi tertunda,
  /// dan 5 waktu × 12 hari = 60.
  static const int maxDays = 12;

  static const int _stridePerDay = 10;

  static List<PrayerAlarm> plan({
    required List<PrayerSchedule> days,
    required AdhanSettings settings,
    required DateTime now,
    int maxAlarms = 60,
    bool Function(DateTime date)? isExcluded,
  }) {
    if (!settings.enabled) return const [];

    final alarms = <PrayerAlarm>[];
    final dayCount = days.length < maxDays ? days.length : maxDays;

    for (var dayIndex = 0; dayIndex < dayCount; dayIndex++) {
      final prayerTimes = days[dayIndex];
      if (isExcluded?.call(prayerTimes.dzuhur) ?? false) continue;
      for (final prayer in AdhanSettings.fivePrayers) {
        if (!settings.activePrayers.contains(prayer)) continue;

        final time = prayerTimes.getTimeFor(prayer);
        if (!time.isAfter(now)) continue;

        alarms.add(
          PrayerAlarm(
            id:
                firstNotificationId +
                dayIndex * _stridePerDay +
                offsetOf(prayer),
            prayer: prayer,
            time: time,
          ),
        );
      }
    }

    alarms.sort((a, b) => a.time.compareTo(b.time));
    return alarms.length <= maxAlarms ? alarms : alarms.sublist(0, maxAlarms);
  }

  /// Batas telat bunyi adzan. Notifikasi yang diketik setelah lewat batas ini
  /// hanya membuka aplikasi; adzan tidak diputar karena waktunya sudah lewat.
  static const Duration maxPlaybackDelay = Duration(minutes: 5);

  /// Apakah adzan untuk [scheduledAt] masih layak diputar pada [now].
  static bool isPlayable(DateTime? scheduledAt, DateTime now) {
    if (scheduledAt == null) return false;
    return now.difference(scheduledAt) <= maxPlaybackDelay;
  }

  /// Posisi tetap tiap waktu di dalam satu hari, dipakai untuk menyusun id.
  static int offsetOf(PrayerType prayer) {
    switch (prayer) {
      case PrayerType.subuh:
        return 0;
      case PrayerType.dzuhur:
        return 1;
      case PrayerType.ashar:
        return 2;
      case PrayerType.maghrib:
        return 3;
      case PrayerType.isya:
        return 4;
      case PrayerType.terbit:
        return 9;
    }
  }

  /// Alarm berikutnya yang masih akan berbunyi setelah [now].
  static PrayerAlarm? nextAlarm(
    List<PrayerSchedule> days, {
    required AdhanSettings settings,
    required DateTime now,
  }) {
    final alarms = plan(days: days, settings: settings, now: now, maxAlarms: 1);
    return alarms.isEmpty ? null : alarms.first;
  }
}
