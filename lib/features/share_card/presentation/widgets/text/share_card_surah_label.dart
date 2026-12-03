import 'package:flutter/material.dart';

import '../../share_card_data.dart';
import '../share_card_scope.dart';
import 'share_card_subject_label.dart';

/// Label nama surah di kepala kartu; bisa disembunyikan lewat alat Elemen.
class ShareCardSurahLabel extends StatelessWidget {
  final ShareCardSubject subject;
  final ShareCardVerseData data;
  final TextStyle style;

  const ShareCardSurahLabel({
    super.key,
    required this.subject,
    required this.data,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    if (!ShareCardCanvasScope.showsSurahName(context)) {
      return const SizedBox.shrink();
    }
    return Text(shareCardSubjectLabel(context, subject, data), style: style);
  }
}
