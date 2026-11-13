import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../paint/share_card_arch.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';

/// Gaya "zamrud": latar gradasi hijau gelap dengan garis lengkung mihrab.
class ShareCardZamrudCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool transparent;

  const ShareCardZamrudCard({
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
                colors: [colors.accentDeep, colors.planSurfaceEnd],
              ),
            ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: ShareCardArchStrokePainter(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
            child: Column(
              children: [
                const ShareCardBrand(color: Colors.white70),
                ShareCardDomainLabel(
                  color: Colors.white.withValues(alpha: 0.45),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '۞',
                        style: TextStyle(
                          fontSize: 28.0,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      ShareCardArabicText(
                        text: data.arabicText,
                        color: Colors.white,
                        size: 20.0,
                      ),
                      const SizedBox(height: 16.0),
                      ShareCardBodyText(
                        data: data,
                        textColor: Colors.white.withValues(alpha: 0.78),
                      ),
                    ],
                  ),
                ),
                Text(
                  data.sourceLabel,
                  textAlign: TextAlign.center,
                  style: typography.caption.copyWith(
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
