import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';

import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_settings.dart';
import 'reminder_hour_tile.dart';
import 'reminder_time.dart';

/// Baris pemilih jam kirim khusus pengingat `behind` (jaring pengaman).
///
/// Hanya tampil saat pengingat `behind` aktif (Pro). Jam behind wajib minimal
/// `sendHour + 2` dan maksimal 23. Bila [ReminderSettings.behindSendHour]
/// belum dipilih (null), server memakai default `sendHour + 2`.
class BehindSendHourTile extends StatelessWidget {
  final ReminderSettings settings;
  final bool enabled;
  final ValueChanged<int> onHourSelected;

  const BehindSendHourTile({
    super.key,
    required this.settings,
    required this.onHourSelected,
    this.enabled = true,
  });

  int get _effectiveBehindHour {
    final behind = settings.behindSendHour;
    if (behind != null) return behind;
    final fallback = settings.sendHour + 2;
    return fallback > 23 ? 23 : fallback;
  }

  Future<void> _pickHour(BuildContext context) async {
    final colors = context.colors;
    final initial = ReminderTime.timeOfDayFromMinutes(
      _effectiveBehindHour * 60,
    );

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
    // Pengguna Free tidak boleh mengubah jam behind (Pro).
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

    return ReminderHourTile(
      title: l10n.reminderBehindSendHourTitle,
      time: ReminderTime.formatSendHour(_effectiveBehindHour),
      locked: isFree,
      enabled: enabled,
      subtitle: isFree
          ? l10n.reminderProRequiredSubtitle
          : l10n.reminderBehindSendHourMin(
              ReminderTime.formatSendHour(settings.sendHour + 2),
            ),
      onTap: () => _handleTap(context),
    );
  }
}
