import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';

import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_settings.dart';
import 'reminder_time.dart';

/// Baris pemilih jam kirim.
///
/// Yang ditampilkan adalah jam yang akan dialami pengguna
/// ([ReminderSettings.effectiveSendTime]), bukan jam yang dipilihnya mentah —
/// jam tenang bisa menggesernya.
///
/// Pengguna Free tidak boleh mengubah jam kirim (422
/// REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED). Jika Free mencoba ubah, tampilkan
/// paywall ke Pro.
class SendHourTile extends StatelessWidget {
  final ReminderSettings settings;
  final bool enabled;
  final ValueChanged<int> onHourSelected;

  const SendHourTile({
    super.key,
    required this.settings,
    required this.onHourSelected,
    this.enabled = true,
  });

  Future<void> _pickHour(BuildContext context) async {
    final colors = context.colors;
    final initial = ReminderTime.timeOfDayFromMinutes(settings.sendHour * 60);

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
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

  void _handleTap(BuildContext context) {
    // Free user mencoba ubah jam -> paywall Pro
    if (settings.tier == ReminderTier.free) {
      QfPaywallBottomSheet.show(context: context);
      return;
    }
    _pickHour(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isFree = settings.tier == ReminderTier.free;

    final displayedTime = settings.effectiveSendTime.isNotEmpty
        ? settings.effectiveSendTime
        : ReminderTime.formatSendHour(settings.sendHour);

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: QfSettingsTile(
        title: 'Jam kirim',
        subtitle: isFree && settings.sendHourIsCustom
            ? 'Jam custom — ubah butuh Qurafy Pro'
            : settings.shifted
            ? 'Disesuaikan dari jam '
                  '${ReminderTime.formatSendHour(settings.sendHour)}'
            : 'Satu jam untuk semua pengingat',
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
            if (isFree && settings.sendHourIsCustom)
              Icon(LucideIcons.lock, size: 14, color: colors.accent)
            else
              Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
          ],
        ),
        onTap: enabled ? () => _handleTap(context) : null,
      ),
    );
  }
}
