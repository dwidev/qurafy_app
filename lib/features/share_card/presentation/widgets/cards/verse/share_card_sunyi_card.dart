import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "sunyi": banyak ruang kosong, aksen garis hijau di kiri nama surah.
class ShareCardSunyiCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;

  const ShareCardSunyiCard({
    super.key,
    required this.data,
    required this.subject,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: colors.paper,
      padding: const EdgeInsets.fromLTRB(30.0, 28.0, 30.0, 24.0),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 3.0, height: 24.0, color: colors.accent),
              const SizedBox(width: 10.0),
              Expanded(
                child: ShareCardSurahLabel(
                  subject: subject,
                  data: data,
                  style: typography.label.copyWith(
                    fontSize: 11.0,
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ShareCardArabicText(
                  text: data.arabicText,
                  color: colors.ink,
                  size: 22.0,
                ),
                const SizedBox(height: 18.0),
                ShareCardBodyText(data: data, textColor: colors.body),
              ],
            ),
          ),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: 12.0),
          ShareCardFooter(sourceColor: colors.faint, brandColor: colors.ink),
        ],
      ),
    );
  }
}
