import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_domain_label.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "dua nada": separuh gelap untuk ayat, separuh terang untuk terjemahan.
class ShareCardDuaNadaCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;

  const ShareCardDuaNadaCard({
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
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            data.dateLabel,
                            style: typography.caption.copyWith(
                              fontSize: 9.5,
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          ShareCardDomainLabel(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6.0),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShareCardArabicText(
                          text: data.arabicText,
                          color: Colors.white,
                          size: 20.0,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26.0, 22.0, 26.0, 20.0),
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
                  const SizedBox(height: 12.0),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ShareCardBodyText(
                        data: data,
                        textColor: colors.body,
                        flexible: false,
                      ),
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
