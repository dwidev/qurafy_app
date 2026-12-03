import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/notification_preferences.dart';

/// Menjelaskan jam kirim mutiara ayat yang benar-benar akan dipakai.
///
/// Jam kirimnya tetap untuk semua pengguna
/// ([NotificationPreferences.hikmahSendTime]); jam tenang hanya bisa
/// menggesernya. Menampilkan jam tetap saat ia bergeser berarti menampilkan jam
/// yang tidak akan pernah dialami pengguna.
class HikmahShiftNotice extends StatelessWidget {
  final NotificationPreferences preferences;

  const HikmahShiftNotice({super.key, required this.preferences});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final effectiveTime = preferences.hikmahEffectiveSendTime.isNotEmpty
        ? preferences.hikmahEffectiveSendTime
        : NotificationPreferences.hikmahSendTime;

    final text = preferences.hikmahShifted
        ? l10n.notifHikmahShiftedNotice(
            effectiveTime,
            NotificationPreferences.hikmahSendTime,
          )
        : l10n.notifHikmahSendTimeNotice(effectiveTime);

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
