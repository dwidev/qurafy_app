import 'package:flutter/material.dart';

import '../../share_card_data.dart';
import 'share_card_translation_text.dart';

/// Isi kartu ayat: terjemahan dengan warna tinta kartu.
class ShareCardBodyText extends StatelessWidget {
  final ShareCardVerseData data;
  final Color textColor;
  final bool flexible;

  const ShareCardBodyText({
    super.key,
    required this.data,
    required this.textColor,
    this.flexible = true,
  });

  @override
  Widget build(BuildContext context) {
    return ShareCardTranslationText(
      text: data.translation,
      color: textColor,
      flexible: flexible,
    );
  }
}
