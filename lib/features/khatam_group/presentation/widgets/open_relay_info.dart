import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_info_dialog.dart';

/// Tampilkan dialog info "Bagian terbuka" — **satu fungsi** yang dipakai oleh
/// detail grup dan papan giliran, supaya judul & wording tak pernah melenceng.
Future<void> showOpenRelayInfo(BuildContext context) {
  final l10n = context.l10n;
  return QfInfoDialog.show(
    context: context,
    title: l10n.khatamGroupOpenSlots,
    icon: LucideIcons.info,
    sections: [
      QfInfoSection(l10n.khatamGroupOpenRelayBody),
      QfInfoSection(l10n.khatamGroupOpenRelayReason),
      QfInfoSection(
        l10n.khatamGroupRegenerateInfo,
        heading: l10n.khatamGroupRegenerate,
      ),
    ],
  );
}
