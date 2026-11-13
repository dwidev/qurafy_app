import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../paint/share_card_starfield_painter.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "malam": gradasi gelap dengan tabur bintang.
class ShareCardMalamCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool transparent;

  const ShareCardMalamCard({
    super.key,
    required this.data,
    required this.subject,
    this.transparent = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: transparent
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
              ),
            ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: ShareCardStarfieldPainter(
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
            child: Column(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ShareCardSurahLabel(
                        subject: subject,
                        data: data,
                        style: typography.caption.copyWith(
                          fontSize: 10.0,
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                      const SizedBox(height: 16.0),
                      ShareCardArabicText(
                        text: data.arabicText,
                        color: Colors.white,
                        size: 21.0,
                      ),
                      const SizedBox(height: 18.0),
                      ShareCardBodyText(
                        data: data,
                        textColor: Colors.white.withValues(alpha: 0.78),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 1.0,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
                const SizedBox(height: 14.0),
                ShareCardFooter(
                  sourceColor: Colors.white.withValues(alpha: 0.4),
                  brandColor: Colors.white,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
