import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

import '../../domain/entities/notification_preferences.dart';
import 'notification_switch_tile.dart';

/// Baris pemilih jam kirim mutiara ayat.
///
/// Yang ditampilkan adalah jam yang akan dialami pengguna
/// ([NotificationPreferences.hikmahEffectiveSendTime]), bukan jam yang
/// dipilihnya mentah — jam tenang bisa menggesernya.
class HikmahSendHourTile extends StatelessWidget {
  final NotificationPreferences preferences;
  final bool enabled;
  final ValueChanged<int> onHourSelected;

  const HikmahSendHourTile({
    super.key,
    required this.preferences,
    required this.onHourSelected,
    this.enabled = true,
  });

  Future<void> _pickHour(BuildContext context) async {
    final colors = context.colors;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: preferences.hikmahSendHour.clamp(0, 23),
        minute: 0,
      ),
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: colors.ink,
              onPrimary: colors.paper,
              surface: colors.surface,
              onSurface: colors.ink,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null) return;
    onHourSelected(picked.hour);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final displayedTime = preferences.hikmahEffectiveSendTime.isNotEmpty
        ? preferences.hikmahEffectiveSendTime
        : formatSendHour(preferences.hikmahSendHour);

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: QfSettingsTile(
        title: 'Jam kirim',
        subtitle: preferences.hikmahShifted
            ? 'Disesuaikan dari jam '
                  '${formatSendHour(preferences.hikmahSendHour)}'
            : 'Jam mutiara ayat dikirim',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayedTime,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: QurafySpacing.space1),
            Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
          ],
        ),
        onTap: enabled ? () => _pickHour(context) : null,
      ),
    );
  }
}

/// Menjelaskan jam kirim yang benar-benar akan dipakai.
///
/// Menampilkan jam pilihan saat jam tenang menggesernya berarti menampilkan jam
/// yang tidak akan pernah dialami pengguna.
class HikmahShiftNotice extends StatelessWidget {
  final NotificationPreferences preferences;

  const HikmahShiftNotice({super.key, required this.preferences});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final effectiveTime = preferences.hikmahEffectiveSendTime.isNotEmpty
        ? preferences.hikmahEffectiveSendTime
        : formatSendHour(preferences.hikmahSendHour);

    final text = preferences.hikmahShifted
        ? 'Mutiara ayat dikirim sekitar $effectiveTime, disesuaikan dari jam '
              '${formatSendHour(preferences.hikmahSendHour)} agar tidak masuk '
              'jam tenang.'
        : 'Mutiara ayat dikirim sekitar $effectiveTime.';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 16, color: colors.muted),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              text,
              style: typography.caption.copyWith(
                color: colors.muted,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
