import 'package:flutter/material.dart';

import '../../share_card_data.dart';
import 'session/share_card_session_card.dart';
import 'verse/share_card_verse_card.dart';

/// Isi kartu bagikan: memilih kartu ayat atau kartu tilawah dari datanya.
///
/// Satu-satunya tempat yang tahu kedua jenis kartu, sehingga pratinjau cukup
/// menyerahkan data dan pilihan tampilan.
class ShareCardContent extends StatelessWidget {
  final ShareCardData data;
  final ShareCardStyle style;
  final ShareCardSessionStyle sessionStyle;
  final ShareCardSubject subject;
  final ShareCardRatio ratio;
  final bool hasBackdrop;
  final bool darkBackdrop;
  final bool hasGradient;

  /// Tanpa latar: permukaan kartu dan lapisan latar tidak digambar.
  final bool transparent;

  const ShareCardContent({
    super.key,
    required this.data,
    required this.style,
    required this.sessionStyle,
    required this.subject,
    required this.ratio,
    required this.hasBackdrop,
    required this.darkBackdrop,
    required this.hasGradient,
    required this.transparent,
  });

  @override
  Widget build(BuildContext context) => switch (data) {
    ShareCardSessionData session => ShareCardSessionCard(
      data: session,
      style: sessionStyle,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
      transparent: transparent,
    ),
    ShareCardVerseData verse => ShareCardVerseCard(
      data: verse,
      subject: subject,
      style: style,
      ratio: ratio,
      onPhoto: hasBackdrop,
      transparent: transparent,
    ),
  };
}
