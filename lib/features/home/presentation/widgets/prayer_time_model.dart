import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum PrayerTime { subuh, dzuhur, ashar, maghrib, isya }

class PrayerInfo {
  final String label;
  final String time;
  final IconData icon;

  const PrayerInfo({
    required this.label,
    required this.time,
    required this.icon,
  });
}

const Map<PrayerTime, PrayerInfo> prayerTimesData = {
  PrayerTime.subuh: PrayerInfo(
    label: 'Subuh',
    time: '04:45',
    icon: LucideIcons.moonStar,
  ),
  PrayerTime.dzuhur: PrayerInfo(
    label: 'Dzuhur',
    time: '12:00',
    icon: LucideIcons.sun,
  ),
  PrayerTime.ashar: PrayerInfo(
    label: 'Ashar',
    time: '15:15',
    icon: LucideIcons.sunDim,
  ),
  PrayerTime.maghrib: PrayerInfo(
    label: 'Maghrib',
    time: '18:05',
    icon: LucideIcons.sunset,
  ),
  PrayerTime.isya: PrayerInfo(
    label: 'Isya',
    time: '19:15',
    icon: LucideIcons.moon,
  ),
};
