import 'package:flutter/material.dart';

import '../../../../../core/widgets/qf_watermark.dart';
import '../share_card_scope.dart';

/// Watermark brand kartu bagikan; bisa disembunyikan lewat alat Elemen.
class ShareCardBrand extends StatelessWidget {
  final Color color;

  const ShareCardBrand({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    if (!ShareCardCanvasScope.showsWatermark(context)) {
      return const SizedBox.shrink();
    }

    return QfWatermark(logoSize: 20.0, gap: 1.0, color: color);
  }
}
