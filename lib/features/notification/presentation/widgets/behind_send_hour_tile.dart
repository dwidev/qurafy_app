import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';

import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_settings.dart';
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
    final colors = context.colors;
    final typography = context.typography;
    final isFree = settings.tier == ReminderTier.free;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: QfSettingsTile(
        title: 'Jam ketika tertinggal',
        subtitle: isFree
            ? 'Butuh Qurafy Pro'
            : 'Minimal ${ReminderTime.formatSendHour(settings.sendHour + 2)} '
                  '(2 jam setelah jam kirim)',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ReminderTime.formatSendHour(_effectiveBehindHour),
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: QurafySpacing.space1),
            if (isFree)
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
