import 'package:flutter/material.dart';

import 'share_card_brand.dart';
import 'share_card_domain_label.dart';

/// Kaki kartu: label sumber di kiri, watermark brand di kanan.
class ShareCardFooter extends StatelessWidget {
  final Color sourceColor;
  final Color brandColor;
  final bool showDomain;

  const ShareCardFooter({
    super.key,
    required this.sourceColor,
    required this.brandColor,
    this.showDomain = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (showDomain) ...[
          Flexible(child: ShareCardDomainLabel(color: sourceColor)),
          const SizedBox(width: 10.0),
        ],
        Spacer(),
        ShareCardBrand(color: brandColor),
      ],
    );
  }
}
