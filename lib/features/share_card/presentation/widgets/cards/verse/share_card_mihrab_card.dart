import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../paint/share_card_arch.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_domain_label.dart';
import '../../text/share_card_fit_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "mihrab": blok ayat di dalam lengkung mihrab, terjemahan di bawahnya.
class ShareCardMihrabCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final ShareCardRatio ratio;

  const ShareCardMihrabCard({
    super.key,
    required this.data,
    required this.subject,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isFeed = ratio == ShareCardRatio.feed;

    return Container(
      color: colors.surface,
      padding: EdgeInsets.fromLTRB(
        22.0,
        isFeed ? 16.0 : 22.0,
        22.0,
        isFeed ? 12.0 : 18.0,
      ),
      child: Column(
        children: [
          Row(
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
              ShareCardDomainLabel(color: colors.faint),
            ],
          ),
          SizedBox(height: isFeed ? 8.0 : 14.0),
          Expanded(
            flex: isFeed ? 4 : 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipPath(
                  clipper: ShareCardArchClipper(),
                  child: ColoredBox(color: colors.accentFaint),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    18.0,
                    isFeed ? 14.0 : 20.0,
                    18.0,
                    isFeed ? 10.0 : 12.0,
                  ),
                  child: Column(
                    children: [
                      if (!isFeed)
                        Text(
                          '۞',
                          style: TextStyle(
                            fontSize: 26.0,
                            color: colors.accent,
                          ),
                        ),
                      if (!isFeed) const SizedBox(height: 6.0),
                      Expanded(
                        child: Center(
                          child: ShareCardFitText(
                            text: data.arabicText,
                            kind: ShareCardTextKind.arabic,
                            textDirection: TextDirection.rtl,
                            heightFraction: 0.32,
                            style: typography.arabic.copyWith(
                              fontSize: 18.0,
                              height: 1.9,
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: isFeed ? 10.0 : 16.0),
          Expanded(
            flex: isFeed ? 5 : 3,
            child: Center(
              child: ShareCardFitText(
                text: data.translation,
                kind: ShareCardTextKind.translation,
                heightFraction: 0.22,
                style: typography.body.copyWith(
                  fontSize: 11.5,
                  height: 1.55,
                  color: colors.body,
                ),
              ),
            ),
          ),
          SizedBox(height: isFeed ? 8.0 : 12.0),
          ShareCardFooter(
            sourceColor: colors.faint,
            brandColor: colors.ink,
            showDomain: false,
          ),
        ],
      ),
    );
  }
}
