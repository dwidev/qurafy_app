import 'package:flutter/material.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/widgets/chips/qf_pill.dart';
import '../../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../../../core/widgets/qf_pro_badge.dart';
import '../../../domain/constants/share_card_pro_catalog.dart';
import '../../share_card_data.dart';
import '../../share_card_pro_access.dart';

/// Isi panel "Font ayat". Font Pro ditandai badge dan membuka paywall saat
/// ditekan; font gratis langsung diterapkan.
class ShareCardFontPicker extends StatelessWidget {
  final ShareCardFont selected;
  final ValueChanged<ShareCardFont> onChanged;

  const ShareCardFontPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isPro = ShareCardProAccess.watch(context);

    return Wrap(
      spacing: QurafySpacing.space2,
      runSpacing: QurafySpacing.space2,
      children: [
        for (final font in ShareCardFont.values)
          QfPill(
            label: font.label,
            isSelected: selected == font,
            leading: ShareCardProCatalog.locksFont(font, isPro: isPro)
                ? const QfProBadge(size: 7.0)
                : null,
            onTap: () => ShareCardProCatalog.locksFont(font, isPro: isPro)
                ? QfPaywallBottomSheet.show(context: context)
                : onChanged(font),
          ),
      ],
    );
  }
}
