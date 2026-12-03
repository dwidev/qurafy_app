import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';

import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_settings.dart';
import 'reminder_hour_tile.dart';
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
    final l10n = context.l10n;
    final isFree = settings.tier == ReminderTier.free;

    final displayedTime = settings.effectiveSendTime.isNotEmpty
        ? settings.effectiveSendTime
        : ReminderTime.formatSendHour(settings.sendHour);

    return ReminderHourTile(
      title: l10n.reminderSendHourTitle,
      time: displayedTime,
      locked: isFree,
      enabled: enabled,
      subtitle: isFree
          ? l10n.reminderProRequiredSubtitle
          : settings.shifted
          ? l10n.reminderSendHourAdjusted(
              ReminderTime.formatSendHour(settings.sendHour),
            )
          : l10n.reminderSendHourSubtitle,
      onTap: () => _handleTap(context),
    );
  }
}
