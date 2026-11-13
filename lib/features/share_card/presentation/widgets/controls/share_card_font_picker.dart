import 'package:flutter/material.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/widgets/chips/qf_pill.dart';
import '../../share_card_data.dart';

/// Isi panel "Font ayat".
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
    return Wrap(
      spacing: QurafySpacing.space2,
      runSpacing: QurafySpacing.space2,
      children: [
        for (final font in ShareCardFont.values)
          QfPill(
            label: font.label,
            isSelected: selected == font,
            onTap: () => onChanged(font),
          ),
      ],
    );
  }
}
