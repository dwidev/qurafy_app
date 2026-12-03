import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_kind_state.dart';
import 'reminder_time.dart';

/// Baris keterangan untuk satu jenis pengingat.
///
/// `nextSendAt` boleh kosong meski jenisnya menyala: artinya tidak ada rencana
/// aktif, jadi pengingatnya sedang menunggu. Itu bukan kesalahan, dan tidak
/// ditampilkan sebagai kesalahan.
String reminderNextSendLine(BuildContext context, ReminderKindState state) {
  final l10n = context.l10n;
  if (!state.isActive) return _kindDescription(l10n, state);

  final locale = Localizations.localeOf(context).toString();
  final formatted = ReminderTime.formatNextSendAt(
    state.nextSendAt,
    locale: locale,
  );
  if (formatted == null) {
    return l10n.reminderNoActivePlan;
  }

  return l10n.reminderNextSendAt(formatted);
}

String _kindDescription(AppLocalizations l10n, ReminderKindState state) {
  switch (state.kind) {
    case ReminderKind.daily:
      return l10n.reminderDailyDesc;
    case ReminderKind.weekend:
      return l10n.reminderWeekendDesc;
    case ReminderKind.behind:
      return l10n.reminderBehindDesc;
    case ReminderKind.resume:
      return l10n.reminderResumeDesc;
  }
}
