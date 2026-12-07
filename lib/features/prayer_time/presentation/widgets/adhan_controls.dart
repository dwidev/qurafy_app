import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_schedule.dart';

/// Daftar sakelar lima waktu sholat wajib dengan status terbaca jelas.
///
/// Tiap baris menyediakan target sentuh minimal 56dp, indikator status teks
/// dan titik agar tidak bergantung pada warna saja, serta label pembaca layar
/// eksplisit pada tiap sakelar. Saat sakelar induk mati, teks tetap terbaca
/// memakai token `muted` alih-alih menurunkan opasitas kartu.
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

/// Satu baris pengaturan waktu sholat dengan area sentuh penuh dan label aksesibilitas.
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
    final l10n = context.l10n;
    final effectiveActive = isEnabled && isActive;

    return InkWell(
      excludeFromSemantics: true,
      onTap: onChanged != null ? () => onChanged!(!isActive) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space2,
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 8.0,
                  height: 8.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: effectiveActive ? colors.accentDeep : colors.muted,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: typography.body.copyWith(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                        color: effectiveActive ? colors.ink : colors.muted,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      effectiveActive
                          ? l10n.prayerTimeReminderOn
                          : l10n.prayerTimeReminderOff,
                      style: typography.caption.copyWith(
                        fontSize: 12.5,
                        color: effectiveActive
                            ? colors.accentDeep
                            : colors.muted,
                        height: 1.3,
                      ),
                    ),
                  ],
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
