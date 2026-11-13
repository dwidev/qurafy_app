import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_domain_label.dart';
import '../../text/share_card_footer.dart';

/// Gaya "potret": lingkaran tipis di latar, tanggal di kanan atas.
class ShareCardPotretCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool onPhoto;

  const ShareCardPotretCard({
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
      color: onPhoto ? Colors.transparent : colors.paper,
      padding: const EdgeInsets.fromLTRB(28.0, 26.0, 28.0, 22.0),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: 0.82,
                  child: AspectRatio(
                    aspectRatio: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: onPhoto
                              ? Colors.white.withValues(alpha: 0.14)
                              : colors.edge,
                          width: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    ShareCardArabicText(
                      text: data.arabicText,
                      color: colors.ink,
                      size: 24.0,
                    ),
                    const SizedBox(height: 18.0),
                    Container(width: 26.0, height: 1.0, color: colors.accent),
                    const SizedBox(height: 18.0),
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
        ],
      ),
    );
  }
}
