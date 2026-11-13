import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';
import '../../share_card_data.dart';

/// Label domain kartu, ditempatkan terpisah dari watermark brand.
class ShareCardDomainLabel extends StatelessWidget {
  final Color color;
  final double? fontSize;

  const ShareCardDomainLabel({super.key, required this.color, this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Text(
      kShareCardDomainLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.caption.copyWith(
        fontSize: fontSize ?? 7.5,
        color: color.withValues(alpha: 0.65),
      ),
    );
  }
}
