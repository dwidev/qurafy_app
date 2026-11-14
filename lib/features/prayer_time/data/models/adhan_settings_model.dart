import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_schedule.dart';

/// Bentuk penyimpanan [AdhanSettings] di perangkat.
///
/// Nilai yang rusak atau tidak dikenal jatuh ke bawaan (mati, mode adzan):
/// fitur suara tidak boleh menyala sendiri karena data yang gagal dibaca.
class AdhanSettingsModel extends AdhanSettings {
  const AdhanSettingsModel({
    super.enabled,
    super.mode,
    super.activePrayers,
    super.playFullAdhanInApp,
  });

  factory AdhanSettingsModel.fromJson(Map<String, dynamic> json) {
    return AdhanSettingsModel(
      enabled: json['enabled'] as bool? ?? false,
      mode: PrayerSoundMode.fromWire(json['mode'] as String?),
      activePrayers: _prayersFromJson(json['activePrayers']),
      playFullAdhanInApp: json['playFullAdhanInApp'] as bool? ?? true,
    );
  }

  factory AdhanSettingsModel.fromEntity(AdhanSettings settings) {
    return AdhanSettingsModel(
      enabled: settings.enabled,
      mode: settings.mode,
      activePrayers: settings.activePrayers,
      playFullAdhanInApp: settings.playFullAdhanInApp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'mode': mode.wireValue,
      'activePrayers': activePrayers.map((prayer) => prayer.name).toList(),
      'playFullAdhanInApp': playFullAdhanInApp,
    };
  }

  static Set<PrayerType> _prayersFromJson(Object? raw) {
    if (raw is! List) return AdhanSettings.fivePrayers;

    final parsed = <PrayerType>{};
    for (final name in raw.whereType<String>()) {
      for (final prayer in AdhanSettings.fivePrayers) {
        if (prayer.name == name) parsed.add(prayer);
      }
    }
    return parsed.isEmpty
        ? AdhanSettings.fivePrayers
        : Set.unmodifiable(parsed);
  }
}
