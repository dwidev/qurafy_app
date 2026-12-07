import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_schedule.dart';

/// Daftar sakelar lima waktu sholat wajib bergaya baris pengaturan sistem.
///
/// Tiap baris memuat nama waktu dan satu sakelar bertarget sentuh minimal 48dp,
/// dipisahkan garis 1px `edgeSoft`. Saat sakelar induk mati, label memakai
/// warna `muted` agar status nonaktif tetap terbaca tanpa opasitas tambahan.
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
    final colors = context.colors;
    final l10n = context.l10n;
    final prayers = PrayerType.values
        .where((prayer) => AdhanSettings.fivePrayers.contains(prayer))
        .toList();

    return Column(
      children: [
        for (var index = 0; index < prayers.length; index++) ...[
          if (index > 0)
            Divider(color: colors.edgeSoft, height: 1.0, thickness: 1.0),
          _PrayerToggleRow(
            label: _prayerLabel(l10n, prayers[index]),
            semanticLabel: l10n.prayerTimeSwitchSemantic(
              _prayerLabel(l10n, prayers[index]),
            ),
            isEnabled: settings.enabled,
            isActive: settings.activePrayers.contains(prayers[index]),
            onChanged: settings.enabled
                ? (value) => onChanged(
                    settings.copyWith(
                      activePrayers: _toggle(prayers[index], value),
                    ),
                  )
                : null,
          ),
        ],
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

/// Tinggi minimum satu baris waktu sholat agar selaras dengan `SettingsItem`.
const double _prayerRowMinHeight = 62.0;

/// Satu baris sakelar waktu sholat dengan area sentuh penuh dan label pembaca layar.
class _PrayerToggleRow extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final bool isEnabled;
  final bool isActive;
  final ValueChanged<bool>? onChanged;

  const _PrayerToggleRow({
    required this.label,
    required this.semanticLabel,
    required this.isEnabled,
    required this.isActive,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      excludeFromSemantics: true,
      onTap: onChanged != null ? () => onChanged!(!isActive) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _prayerRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: QurafySpacing.space3,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.w500,
                      color: isEnabled ? colors.ink : colors.muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Semantics(
                label: semanticLabel,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48.0,
                    minHeight: 48.0,
                  ),
                  child: Center(
                    child: Switch.adaptive(
                      value: isActive,
                      activeTrackColor: colors.accent,
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
