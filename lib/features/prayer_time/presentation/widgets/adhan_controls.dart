import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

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
    final l10n = context.l10n;
    final prayers = PrayerType.values
        .where((prayer) => AdhanSettings.fivePrayers.contains(prayer))
        .toList();

    return Column(
      children: [
        for (final prayer in prayers)
          QfSettingsTile(
            title: _prayerLabel(l10n, prayer),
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

  String _prayerLabel(AppLocalizations l10n, PrayerType prayer) {
    return switch (prayer) {
      PrayerType.subuh => l10n.prayerFajr,
      PrayerType.terbit => l10n.prayerSunrise,
      PrayerType.dzuhur => l10n.prayerDhuhr,
      PrayerType.ashar => l10n.prayerAsr,
      PrayerType.maghrib => l10n.prayerMaghrib,
      PrayerType.isya => l10n.prayerIsha,
    };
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
