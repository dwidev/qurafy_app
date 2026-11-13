import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_domain_label.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "kertas": bingkai tipis di atas permukaan putih, kepala kartu berisi
/// nama surah dan nomor ayat.
class ShareCardKertasCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;

  const ShareCardKertasCard({
    super.key,
    required this.data,
    required this.subject,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: colors.surface,
      padding: const EdgeInsets.all(13.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 20.0),
        decoration: BoxDecoration(
          border: Border.all(color: colors.edge, width: 1.0),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: ShareCardSurahLabel(
                    subject: subject,
                    data: data,
                    style: typography.caption.copyWith(
                      fontSize: 10.0,
                      color: colors.muted,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${data.surahNumber}:${data.verseLabel}',
                      style: typography.caption.copyWith(
                        fontSize: 9.5,
                        color: colors.faint,
                      ),
                    ),
                    ShareCardDomainLabel(color: colors.faint),
                  ],
                ),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 18.0),
                  ShareCardArabicText(
                    text: data.arabicText,
                    color: colors.ink,
                    size: 20.0,
                  ),
                  const SizedBox(height: 14.0),
                  Container(width: 26.0, height: 1.0, color: colors.accent),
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
    );
  }
}
