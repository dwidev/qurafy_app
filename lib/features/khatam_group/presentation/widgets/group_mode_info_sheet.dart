import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_info_dialog.dart';
import '../../domain/entities/khatam_group.dart';
import '../l10n/khatam_group_labels.dart';

/// Penjelasan **cara kerja** satu mode Khatam Bareng — popup informasi.
///
/// Murni informasi: tidak ada aksi membuat grup di sini, supaya menekan baris
/// mode hanya berarti "jelaskan", bukan "buatkan". Bentuknya sengaja memakai
/// [QfInfoDialog] yang sama dengan info metode membaca di sesi baca — judul
/// berikon + deret blok (heading + body) + tombol Tutup. Sumber isi:
/// `docs/khatam-group-ui.md` §4, §6, §8.
class GroupModeInfoSheet {
  GroupModeInfoSheet._();

  static Future<void> show(BuildContext context, KhatamGroupMode mode) {
    final l10n = context.l10n;
    final spec = _ModeInfo.of(l10n, mode);
    return QfInfoDialog.show(
      context: context,
      title: mode.localizedLabel(l10n),
      icon: spec.icon,
      sections: [
        QfInfoSection(spec.tagline),
        QfInfoSection(
          spec.steps.join('\n\n'),
          heading: l10n.khatamGroupHowItWorks,
        ),
        QfInfoSection(spec.note, heading: l10n.khatamGroupWhenToChoose),
        QfInfoSection(l10n.khatamGroupModeLockedInfo),
      ],
    );
  }
}

/// Isi penjelasan tiap mode: ikon, tagline, langkah, catatan.
class _ModeInfo {
  final IconData icon;
  final String tagline;
  final List<String> steps;
  final String note;

  const _ModeInfo({
    required this.icon,
    required this.tagline,
    required this.steps,
    required this.note,
  });

  static _ModeInfo of(AppLocalizations l10n, KhatamGroupMode mode) {
    switch (mode) {
      case KhatamGroupMode.estafet:
        return _ModeInfo(
          icon: LucideIcons.repeat2,
          tagline: l10n.khatamGroupModeRelayDesc,
          steps: [
            l10n.khatamGroupModeRelaySheetDesc,
            l10n.khatamGroupModeRelaySheetSchedule,
            l10n.khatamGroupModeRelaySheetRelay,
          ],
          note: l10n.khatamGroupModeRelaySheetWhen,
        );
      case KhatamGroupMode.bersama:
        return _ModeInfo(
          icon: LucideIcons.usersRound,
          tagline: l10n.khatamGroupModeTogetherDesc,
          steps: [
            l10n.khatamGroupModeTogetherSheetRange,
            l10n.khatamGroupModeTogetherSheetBody,
            l10n.khatamGroupModeTogetherSheetProgress,
          ],
          note: l10n.khatamGroupModeTogetherSheetWhen,
        );
    }
  }
}
