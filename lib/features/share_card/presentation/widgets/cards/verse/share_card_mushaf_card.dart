import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Palet "mushaf" dari roadmap tema (`docs/design-system.md` §2.1) — dipakai
/// hanya untuk artwork kartu bagikan, bukan sebagai token UI baru.
const Color kMushafPaper = Color(0xFFFAF9F7);
const Color kMushafInk = Color(0xFF4A3F35);
const Color kMushafGold = Color(0xFFB08D57);

/// Gaya "mushaf": kertas gading dengan bingkai emas ganda dan pemisah roset.
class ShareCardMushafCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool onPhoto;
  final bool transparent;

  const ShareCardMushafCard({
    super.key,
    required this.data,
    required this.subject,
    required this.onPhoto,
    this.transparent = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final paper = onPhoto || transparent ? Colors.transparent : kMushafPaper;
    final ink = onPhoto ? Colors.white : kMushafInk;
    final gold = onPhoto ? Colors.white.withValues(alpha: 0.55) : kMushafGold;

    return Container(
      color: paper,
      padding: const EdgeInsets.all(15.0),
      child: Container(
        padding: const EdgeInsets.all(6.0),
        decoration: BoxDecoration(
          border: Border.all(color: gold.withValues(alpha: 0.45), width: 1.0),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 16.0),
          decoration: BoxDecoration(
            border: Border.all(color: gold.withValues(alpha: 0.28), width: 0.8),
          ),
          child: Column(
            children: [
              Text('۞', style: TextStyle(fontSize: 26.0, color: gold)),
              const SizedBox(height: 10.0),
              ShareCardSurahLabel(
                subject: subject,
                data: data,
                style: typography.caption.copyWith(
                  fontSize: 10.0,
                  color: ink.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 14.0),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ShareCardArabicText(
                      text: data.arabicText,
                      color: ink,
                      size: 18.0,
                    ),
                    const SizedBox(height: 14.0),
                    Row(
                      children: [
                        Expanded(child: Container(height: 0.8, color: gold)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            '◆',
                            style: TextStyle(fontSize: 7.0, color: gold),
                          ),
                        ),
                        Expanded(child: Container(height: 0.8, color: gold)),
                      ],
                    ),
                    const SizedBox(height: 14.0),
                    ShareCardBodyText(
                      data: data,
                      textColor: ink.withValues(alpha: 0.85),
                    ),
                  ],
                ),
              ),
              ShareCardFooter(
                sourceColor: ink.withValues(alpha: 0.55),
                brandColor: ink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
