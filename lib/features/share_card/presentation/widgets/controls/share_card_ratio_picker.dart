import 'package:flutter/material.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../share_card_data.dart';

/// Isi panel "Rasio": pilihan 4:5 / 9:16 / 16:9 + ukuran ekspor.
class ShareCardRatioPicker extends StatelessWidget {
  final ShareCardRatio selected;
  final ValueChanged<ShareCardRatio> onChanged;

  const ShareCardRatioPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QfSegmentedTabs(
          labels: [for (final ratio in ShareCardRatio.values) ratio.label],
          selectedIndex: selected.index,
          onChanged: (index) => onChanged(ShareCardRatio.values[index]),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          context.l10n.shareCardExportSize(
            (1080 / selected.aspectRatio).round(),
          ),
          style: typography.caption.copyWith(
            fontSize: 10.5,
            color: colors.faint,
          ),
        ),
      ],
    );
  }
}
