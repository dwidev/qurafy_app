import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "kaca": panel kaca buram di tengah kartu.
class ShareCardKacaCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool onPhoto;

  const ShareCardKacaCard({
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
      padding: const EdgeInsets.all(22.0),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.0),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20.0, 22.0, 20.0, 18.0),
              decoration: BoxDecoration(
                color: onPhoto
                    ? Colors.black.withValues(alpha: 0.24)
                    : colors.surface,
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(
                  color: onPhoto
                      ? Colors.white.withValues(alpha: 0.24)
                      : colors.edgeSoft,
                  width: 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShareCardSurahLabel(
                    subject: subject,
                    data: data,
                    style: typography.caption.copyWith(
                      fontSize: 10.0,
                      color: colors.muted,
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  ShareCardArabicText(
                    text: data.arabicText,
                    color: colors.ink,
                    size: 18.0,
                  ),
                  const SizedBox(height: 14.0),
                  Container(width: 26.0, height: 1.0, color: colors.accent),
                  const SizedBox(height: 14.0),
                  ShareCardBodyText(data: data, textColor: colors.body),
                  const SizedBox(height: 18.0),
                  ShareCardFooter(
                    sourceColor: colors.faint,
                    brandColor: colors.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
