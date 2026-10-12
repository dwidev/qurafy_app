import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

import '../../../reminders/domain/entities/quiet_hours.dart';
import 'reminder_time.dart';

/// Sakelar jam tenang beserta jam mulai dan selesainya.
///
/// Rentang dikirim ke server sebagai menit sejak tengah malam, dan boleh
/// melewati tengah malam — server yang menolak rentang yang tidak menyisakan
/// cukup waktu bebas, jadi layar ini tidak menghitungnya sendiri.
class QuietHoursSection extends StatelessWidget {
  final QuietHours quietHours;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<int> onStartChanged;
  final ValueChanged<int> onEndChanged;

  const QuietHoursSection({
    super.key,
    required this.quietHours,
    required this.onEnabledChanged,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  Future<void> _pick(
    BuildContext context, {
    required int initialMinutes,
    required ValueChanged<int> onPicked,
  }) async {
    final colors = context.colors;

    final picked = await showTimePicker(
      context: context,
      initialTime: ReminderTime.timeOfDayFromMinutes(initialMinutes),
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
    onPicked(ReminderTime.minutesFromTimeOfDay(picked));
  }

  Widget _timeTrailing(BuildContext context, int minutes) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ReminderTime.formatMinutes(minutes),
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: QurafySpacing.space1),
        Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        QfSettingsTile(
          title: 'Jam tenang',
          subtitle: 'Pengingat tidak dikirim pada rentang ini',
          trailing: Switch.adaptive(
            value: quietHours.enabled,
            activeTrackColor: colors.accent,
            onChanged: onEnabledChanged,
          ),
        ),
        if (quietHours.enabled && quietHours.startTime.isNotEmpty) ...[
          QfSettingsTile(
            title: 'Mulai',
            subtitle: 'Awal rentang tenang',
            trailing: _timeTrailing(context, quietHours.startMinutes),
            onTap: () => _pick(
              context,
              initialMinutes: quietHours.startMinutes,
              onPicked: onStartChanged,
            ),
          ),
          QfSettingsTile(
            title: 'Selesai',
            subtitle: 'Akhir rentang tenang',
            trailing: _timeTrailing(context, quietHours.endMinutes),
            onTap: () => _pick(
              context,
              initialMinutes: quietHours.endMinutes,
              onPicked: onEndChanged,
            ),
          ),
        ],
      ],
    );
  }
}
