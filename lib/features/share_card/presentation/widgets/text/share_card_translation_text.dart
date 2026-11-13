import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';
import 'share_card_fit_text.dart';

/// Blok terjemahan: mengecil sampai muat; `flexible` dimatikan saat induknya
/// sudah mengatur tinggi sendiri ([Align], mis. di gaya dua nada).
class ShareCardTranslationText extends StatelessWidget {
  final String text;
  final Color color;
  final double size;
  final bool flexible;

  const ShareCardTranslationText({
    super.key,
    required this.text,
    required this.color,
    this.size = 11.5,
    this.flexible = true,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = ShareCardFitText(
      text: text,
      kind: ShareCardTextKind.translation,
      heightFraction: 0.22,
      style: context.typography.body.copyWith(
        fontSize: size,
        height: 1.55,
        color: color,
      ),
    );
    return flexible ? Flexible(child: textWidget) : textWidget;
  }
}
