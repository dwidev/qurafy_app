import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_kind_state.dart';
import 'reminder_next_send_line.dart';

/// Satu jenis pengingat dengan sakelarnya sendiri.
///
/// Tidak ada "nyalakan semua": tiap jenis punya pilihannya sendiri, dan jenis
/// yang belum tersedia di paket pengguna ditandai, bukan disembunyikan.
class ReminderKindTile extends StatelessWidget {
  final ReminderKindState state;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onLockedTap;

  const ReminderKindTile({
    super.key,
    required this.state,
    required this.onChanged,
    this.onLockedTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lockediInTier = !state.availableInTier;

    return QfSettingsTile(
      title: _titleFor(state),
      subtitle: lockediInTier
          ? 'Tersedia di Qurafy Pro'
          : reminderNextSendLine(state),
      trailing: lockediInTier
          ? const QfChip(label: 'PRO', variant: QfChipVariant.completed)
          : Switch.adaptive(
              value: state.isActive,
              activeTrackColor: colors.accent,
              onChanged: onChanged,
            ),
      onTap: lockediInTier ? onLockedTap : null,
    );
  }

  String _titleFor(ReminderKindState state) {
    switch (state.kind) {
      case ReminderKind.daily:
        return 'Pengingat harian';
      case ReminderKind.weekend:
        return 'Jelang akhir pekan';
      case ReminderKind.behind:
        return 'Ketika tertinggal';
      case ReminderKind.resume:
        return 'Saat jeda berakhir';
    }
  }
}
