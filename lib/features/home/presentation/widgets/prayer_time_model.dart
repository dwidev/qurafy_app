import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../prayer_time/domain/entities/prayer_schedule.dart';

export '../../../prayer_time/domain/entities/prayer_schedule.dart'
    show PrayerType, PrayerSchedule;

class PrayerDisplayInfo {
  final String label;
  final String fallbackTime;
  final IconData icon;

  const PrayerDisplayInfo({
    required this.label,
    required this.fallbackTime,
    required this.icon,
  });
}

const Map<PrayerType, PrayerDisplayInfo> prayerDisplayData = {
  PrayerType.subuh: PrayerDisplayInfo(
    label: 'Subuh',
    fallbackTime: '04:45',
    icon: LucideIcons.moonStar,
  ),
  PrayerType.terbit: PrayerDisplayInfo(
    label: 'Terbit',
    fallbackTime: '06:00',
    icon: LucideIcons.sunMedium,
  ),
  PrayerType.dzuhur: PrayerDisplayInfo(
    label: 'Dzuhur',
    fallbackTime: '12:00',
    icon: LucideIcons.sun,
  ),
  PrayerType.ashar: PrayerDisplayInfo(
    label: 'Ashar',
    fallbackTime: '15:15',
    icon: LucideIcons.sunDim,
  ),
  PrayerType.maghrib: PrayerDisplayInfo(
    label: 'Maghrib',
    fallbackTime: '18:05',
    icon: LucideIcons.sunset,
  ),
  PrayerType.isya: PrayerDisplayInfo(
    label: 'Isya',
    fallbackTime: '19:15',
    icon: LucideIcons.moon,
  ),
};

const List<PrayerType> mainDailyPrayers = [
  PrayerType.subuh,
  PrayerType.dzuhur,
  PrayerType.ashar,
  PrayerType.maghrib,
  PrayerType.isya,
];

/// Label nama waktu sholat sesuai bahasa antarmuka aktif.
String prayerLabel(AppLocalizations l10n, PrayerType type) {
  return switch (type) {
    PrayerType.subuh => l10n.prayerFajr,
    PrayerType.terbit => l10n.prayerSunrise,
    PrayerType.dzuhur => l10n.prayerDhuhr,
    PrayerType.ashar => l10n.prayerAsr,
    PrayerType.maghrib => l10n.prayerMaghrib,
    PrayerType.isya => l10n.prayerIsha,
  };
}
