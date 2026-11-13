import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';
import '../share_card_scope.dart';

/// Watermark brand: logo + wordmark "Qurafy"; bisa disembunyikan lewat alat
/// Elemen.
class ShareCardBrand extends StatelessWidget {
  final Color color;

  const ShareCardBrand({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    if (!ShareCardCanvasScope.showsWatermark(context)) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'assets/logo.png',
          width: 20.0,
          height: 20.0,
          filterQuality: FilterQuality.medium,
          cacheWidth: 52,
        ),
        const SizedBox(width: 1.0),
        Text(
          'Qurafy',
          style: context.typography.fontVoice.copyWith(
            fontSize: 12.0,
            color: color,
          ),
        ),
      ],
    );
  }
}
