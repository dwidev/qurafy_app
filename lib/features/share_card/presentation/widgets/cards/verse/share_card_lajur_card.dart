import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_domain_label.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "lajur": kolom aksen gelap di kiri berisi domain yang diputar.
class ShareCardLajurCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool onPhoto;

  const ShareCardLajurCard({
    super.key,
    required this.data,
    required this.subject,
    required this.onPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: onPhoto ? Colors.transparent : colors.surface,
      child: Row(
        children: [
          Container(
            width: 58.0,
            color: onPhoto
                ? Colors.black.withValues(alpha: 0.28)
                : colors.accentDeep,
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: Column(
              children: [
                Text(
                  '۞',
                  style: TextStyle(
                    fontSize: 24.0,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                RotatedBox(
                  quarterTurns: 3,
                  child: ShareCardDomainLabel(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 8.0,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 26.0, 22.0, 22.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShareCardSurahLabel(
                    subject: subject,
                    data: data,
                    style: typography.caption.copyWith(
                      fontSize: 10.0,
                      color: colors.muted,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShareCardArabicText(
                          text: data.arabicText,
                          color: colors.ink,
                          size: 18.0,
                        ),
                        const SizedBox(height: 14.0),
                        ShareCardBodyText(data: data, textColor: colors.body),
                      ],
                    ),
                  ),
                  ShareCardFooter(
                    sourceColor: colors.faint,
                    brandColor: colors.ink,
                    showDomain: false,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
