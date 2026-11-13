import 'package:flutter/material.dart';

import '../../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../share_card_data.dart';

/// Isi panel "Sudut": kartu membulat seperti pratinjau, atau rata penuh
/// supaya PNG tidak punya piksel transparan di keempat sudutnya.
class ShareCardCornersPicker extends StatelessWidget {
  final ShareCardCorners selected;
  final ValueChanged<ShareCardCorners> onChanged;

  const ShareCardCornersPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return QfSegmentedTabs(
      labels: [for (final corners in ShareCardCorners.values) corners.label],
      selectedIndex: selected.index,
      onChanged: (index) => onChanged(ShareCardCorners.values[index]),
    );
  }
}
