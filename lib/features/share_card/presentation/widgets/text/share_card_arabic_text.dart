import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';
import 'share_card_fit_text.dart';

/// Blok ayat Arab: mengecil sampai muat, dibungkus [Flexible] agar tingginya
/// mengikuti sisa ruang induk.
class ShareCardArabicText extends StatelessWidget {
  final String text;
  final Color color;
  final double size;

  const ShareCardArabicText({
    super.key,
    required this.text,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: ShareCardFitText(
        text: text,
        kind: ShareCardTextKind.arabic,
        textDirection: TextDirection.rtl,
        heightFraction: 0.32,
        style: context.typography.arabic.copyWith(
          fontSize: size,
          height: 1.9,
          color: color,
        ),
      ),
    );
  }
}
