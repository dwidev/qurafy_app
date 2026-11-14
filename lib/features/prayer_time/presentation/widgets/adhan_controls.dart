import 'package:flutter/material.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_schedule.dart';

/// Daftar sakelar lima waktu sholat.
///
/// Subjudul sengaja tidak dipakai: nama waktunya sudah menjelaskan dirinya
/// sendiri, dan lima baris bersubjudul membuat kartu ini lebih ramai daripada
/// isi sebenarnya.
class PrayerAlarmToggles extends StatelessWidget {
  final AdhanSettings settings;
  final ValueChanged<AdhanSettings> onChanged;

  const PrayerAlarmToggles({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final prayers = PrayerType.values
        .where((prayer) => AdhanSettings.fivePrayers.contains(prayer))
        .toList();

    return Column(
      children: [
        for (final prayer in prayers)
          QfSettingsTile(
            title: PrayerSchedule.getPrayerName(prayer),
            trailing: Switch.adaptive(
              value: settings.activePrayers.contains(prayer),
              onChanged: settings.enabled
                  ? (value) => onChanged(
                      settings.copyWith(activePrayers: _toggle(prayer, value)),
                    )
                  : null,
            ),
          ),
      ],
    );
  }

  Set<PrayerType> _toggle(PrayerType prayer, bool active) {
    final next = {...settings.activePrayers};
    if (active) {
      next.add(prayer);
    } else {
      next.remove(prayer);
    }
    return next;
  }
}
