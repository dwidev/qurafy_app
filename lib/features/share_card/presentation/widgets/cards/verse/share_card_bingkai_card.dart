import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../share_card_scope.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_subject_label.dart';

/// Gaya "bingkai": kartu berbingkai dengan nomor ayat dan sumber di kaki.
class ShareCardBingkaiCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool onPhoto;

  const ShareCardBingkaiCard({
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
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          color: onPhoto ? Colors.transparent : colors.surface,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: onPhoto ? Colors.white.withValues(alpha: 0.40) : colors.edge,
            width: 1.0,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(22.0, 28.0, 22.0, 20.0),
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShareCardArabicText(
                    text: data.arabicText,
                    color: colors.ink,
                    size: 19.0,
                  ),
                  const SizedBox(height: 18.0),
                  Container(width: 26.0, height: 1.0, color: colors.accent),
                  const SizedBox(height: 18.0),
                  ShareCardBodyText(data: data, textColor: colors.body),
                ],
              ),
            ),
            const SizedBox(height: 20.0),
            if (ShareCardCanvasScope.showsSurahName(context)) ...[
              Center(
                child: Text(
                  '${shareCardSubjectLabel(context, subject, data)} · '
                  '${data.surahNumber}:${data.verseLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: typography.caption.copyWith(
                    fontSize: 9.5,
                    color: colors.faint,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8.0),
            ShareCardFooter(sourceColor: colors.faint, brandColor: colors.ink),
          ],
        ),
      ),
    );
  }
}
