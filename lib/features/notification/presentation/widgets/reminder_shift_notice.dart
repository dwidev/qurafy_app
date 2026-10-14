import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../../reminders/domain/entities/reminder_settings.dart';
import 'reminder_time.dart';

/// Menjelaskan jam kirim yang benar-benar akan dipakai.
///
/// Menampilkan `sendHour` saat jam tenang menggesernya berarti menampilkan jam
/// yang tidak akan pernah dialami pengguna.
class ReminderShiftNotice extends StatelessWidget {
  final ReminderSettings settings;

  const ReminderShiftNotice({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final effectiveTime = settings.effectiveSendTime.isNotEmpty
        ? settings.effectiveSendTime
        : ReminderTime.formatSendHour(settings.sendHour);

    final text = settings.shifted
        ? 'Pengingat dikirim sekitar $effectiveTime, disesuaikan dari jam '
              '${ReminderTime.formatSendHour(settings.sendHour)} agar tidak '
              'masuk jam tenang.'
        : 'Pengingat dikirim sekitar $effectiveTime.';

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
