import 'package:flutter/widgets.dart';

import '../../../../../core/extensions/context_extension.dart';
import '../../share_card_data.dart';

/// Nama subjek kartu: label sumber ayat, atau "Sesi tilawah".
String shareCardSubjectLabel(
  BuildContext context,
  ShareCardSubject subject,
  ShareCardVerseData data,
) => subject == ShareCardSubject.verse
    ? data.sourceLabel
    : context.l10n.shareCardSubjectSession;
